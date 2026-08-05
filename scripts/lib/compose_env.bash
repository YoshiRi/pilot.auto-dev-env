#!/usr/bin/env bash

autoware_compose_repo_root() {
  cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd
}

autoware_compose_cd_repo_root() {
  cd "$(autoware_compose_repo_root)"
}

autoware_compose_require_command() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Error: '$1' is required." >&2
    exit 1
  fi
}

autoware_compose_dotenv_get() {
  local key="$1"
  local file="${2:-.env}"
  local value

  [[ -f "${file}" ]] || return 1

  value="$(
    awk -v key="${key}" '
      /^[[:space:]]*(#|$)/ { next }
      {
        line = $0
        sub(/^[[:space:]]*export[[:space:]]+/, "", line)
        split(line, parts, "=")
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", parts[1])
        if (parts[1] == key) {
          sub(/^[^=]*=/, "", line)
          value = line
        }
      }
      END {
        if (value != "") {
          print value
        }
      }
    ' "${file}"
  )"

  [[ -n "${value}" ]] || return 1

  value="${value%$'\r'}"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"

  if [[ "${value}" == \"*\" && "${value}" == *\" ]]; then
    value="${value:1:${#value}-2}"
  elif [[ "${value}" == \'*\' && "${value}" == *\' ]]; then
    value="${value:1:${#value}-2}"
  fi

  autoware_compose_expand_dotenv_value "${value}"
}

autoware_compose_expand_dotenv_value() {
  local value="$1"
  local home="${HOME:-}"

  if [[ -n "${home}" ]]; then
    value="${value//\$\{HOME\}/${home}}"
    value="${value//\$HOME/${home}}"
    if [[ "${value}" == "~/"* ]]; then
      value="${home}${value:1}"
    fi
  fi

  printf '%s\n' "${value}"
}

autoware_compose_env_or_default() {
  local key="$1"
  local default_value="$2"
  local value

  if [[ -n "${!key:-}" ]]; then
    printf '%s\n' "${!key}"
  elif value="$(autoware_compose_dotenv_get "${key}")"; then
    printf '%s\n' "${value}"
  else
    printf '%s\n' "${default_value}"
  fi
}

autoware_compose_prepare_env() {
  local env_value

  if [[ -z "${CYCLONEDDS_URI:-}" ]]; then
    if env_value="$(autoware_compose_dotenv_get CYCLONEDDS_URI)"; then
      export CYCLONEDDS_URI="${env_value}"
    fi
  fi

  if [[ -z "${DDS_PATH:-}" ]]; then
    if env_value="$(autoware_compose_dotenv_get DDS_PATH)"; then
      export DDS_PATH="${env_value}"
    elif [[ "${CYCLONEDDS_URI:-}" == file://* ]]; then
      export DDS_PATH="${CYCLONEDDS_URI#file://}"
    fi
  fi

  if [[ -z "${CYCLONEDDS_URI:-}" ]]; then
    echo "Error: CYCLONEDDS_URI is not set." >&2
    echo "Set it in .env or export it before running this script." >&2
    exit 1
  fi

  if [[ -z "${DDS_PATH:-}" ]]; then
    echo "Error: DDS_PATH is not set." >&2
    echo "Set DDS_PATH in .env, or use a file:// CYCLONEDDS_URI so it can be inferred." >&2
    exit 1
  fi
}

autoware_compose_export_host_ids() {
  export HOST_UID="${HOST_UID:-$(id -u)}"
  export HOST_GID="${HOST_GID:-$(id -g)}"
}

autoware_compose_dev_files() {
  printf '%s\n' -f compose.yaml -f compose.dev.yaml -f compose.devcontainer.yaml
  if [[ -n "${SSH_AUTH_SOCK:-}" && -e "${SSH_AUTH_SOCK}" ]]; then
    printf '%s\n' -f compose.ssh-agent.yaml
  fi
}

autoware_compose_full_files() {
  local agnocast="${1:-1}"

  printf '%s\n' -f compose.yaml -f compose.full.yaml
  if [[ "${agnocast}" == "1" ]]; then
    printf '%s\n' -f compose.agnocast.yaml
  fi
}

autoware_compose_check_agnocast_host() {
  if [[ ! -e /dev/agnocast ]]; then
    echo "Error: /dev/agnocast is not available on the host." >&2
    echo "Load the Agnocast kernel module on the host, or run with --no-agnocast." >&2
    exit 1
  fi
}

autoware_compose_image_env_value() {
  local image="$1"
  local key="$2"
  local env_lines

  env_lines="$(docker image inspect "${image}" --format '{{range .Config.Env}}{{println .}}{{end}}' 2>/dev/null || true)"
  printf '%s\n' "${env_lines}" |
    awk -F= -v key="${key}" '$1 == key { value = substr($0, length(key) + 2) } END { if (value != "") print value }'
}

autoware_compose_image_digest() {
  local image="$1"
  local digest image_id

  if [[ "${image}" == *@sha256:* ]]; then
    printf '%s\n' "${image}"
    return 0
  fi

  digest="$(docker image inspect "${image}" --format '{{if .RepoDigests}}{{index .RepoDigests 0}}{{end}}' 2>/dev/null || true)"
  if [[ -n "${digest}" ]]; then
    printf '%s\n' "${digest}"
    return 0
  fi

  image_id="$(docker image inspect "${image}" --format '{{.Id}}' 2>/dev/null || true)"
  if [[ -n "${image_id}" ]]; then
    printf 'unavailable (image id: %s)\n' "${image_id}"
  else
    printf 'unavailable (image not present locally)\n'
  fi
}

autoware_compose_cuda_version() {
  local image="$1"
  local value

  value="$(autoware_compose_image_env_value "${image}" CUDA_VERSION)"
  if [[ -n "${value}" ]]; then
    printf '%s\n' "${value}"
    return 0
  fi

  value="$(autoware_compose_image_env_value "${image}" NVIDIA_REQUIRE_CUDA)"
  if [[ -n "${value}" ]]; then
    printf '%s\n' "${value}"
  else
    printf 'unknown\n'
  fi
}

autoware_compose_print_runtime_info() {
  local mode="$1"
  local runtime_image="$2"
  local base_image="${3:-}"
  local ros_distro cuda_version

  echo "[autoware-compose] mode=${mode}"
  echo "[autoware-compose] image=${runtime_image}"
  echo "[autoware-compose] image_digest=$(autoware_compose_image_digest "${runtime_image}")"

  if [[ -n "${base_image}" && "${base_image}" != "${runtime_image}" ]]; then
    echo "[autoware-compose] base_image=${base_image}"
    echo "[autoware-compose] base_image_digest=$(autoware_compose_image_digest "${base_image}")"
  fi

  ros_distro="$(autoware_compose_image_env_value "${runtime_image}" ROS_DISTRO)"
  if [[ -z "${ros_distro}" && -n "${base_image}" ]]; then
    ros_distro="$(autoware_compose_image_env_value "${base_image}" ROS_DISTRO)"
  fi

  cuda_version="$(autoware_compose_cuda_version "${runtime_image}")"
  if [[ "${cuda_version}" == "unknown" && -n "${base_image}" ]]; then
    cuda_version="$(autoware_compose_cuda_version "${base_image}")"
  fi

  echo "[autoware-compose] ros_distro=${ros_distro:-unknown}"
  echo "[autoware-compose] cuda_version=${cuda_version:-unknown}"
}
