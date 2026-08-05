#!/usr/bin/env bash
set -euo pipefail

workspace="${AUTOWARE_WORKSPACE:-/home/aw/autoware}"
image_ref_path="/etc/pilot-auto-dev-env/base-image"
stamp_path="${workspace}/.pilot-auto-dev-image"

bash /opt/pilot-auto-dev-env/scripts/devcontainer/sync_fish_config.sh

echo "[devcontainer] AUTOWARE_IMAGE_REF=${AUTOWARE_IMAGE_REF:-unknown}"
echo "[devcontainer] AUTOWARE_LOCAL_IMAGE_REF=${AUTOWARE_LOCAL_IMAGE_REF:-unknown}"
echo "[devcontainer] ROS_DISTRO=${ROS_DISTRO:-unknown}"
echo "[devcontainer] CUDA_VERSION=${CUDA_VERSION:-unknown}"

if [[ -x /usr/local/bin/autoware-model-sync ]]; then
  /usr/local/bin/autoware-model-sync
elif [[ -f /opt/pilot-auto-dev-env/docker/model_sync.sh ]]; then
  bash /opt/pilot-auto-dev-env/docker/model_sync.sh
fi

if [[ -f "${image_ref_path}" ]]; then
  image_ref="$(cat "${image_ref_path}")"

  if [[ -f "${stamp_path}" ]]; then
    previous_ref="$(cat "${stamp_path}")"
    if [[ "${previous_ref}" != "${image_ref}" ]]; then
      echo "[devcontainer] WARNING: dev base image changed." >&2
      echo "[devcontainer]   previous=${previous_ref}" >&2
      echo "[devcontainer]   current=${image_ref}" >&2
      echo "[devcontainer] Existing build/install artifacts may need a clean rebuild." >&2
    fi
  fi

  printf '%s\n' "${image_ref}" > "${stamp_path}"
fi
