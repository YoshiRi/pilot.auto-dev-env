#!/usr/bin/env bash
set -euo pipefail

echo "[entrypoint] AUTOWARE_MODE=${AUTOWARE_MODE:-unknown}"
echo "[entrypoint] AUTOWARE_IMAGE_REF=${AUTOWARE_IMAGE_REF:-unknown}"
echo "[entrypoint] ROS_DISTRO=${ROS_DISTRO:-unknown}"
echo "[entrypoint] CUDA_VERSION=${CUDA_VERSION:-unknown}"

sourced_setup_paths=":"

source_setup_if_exists() {
  local setup_path="$1"

  if [[ -f "${setup_path}" ]]; then
    if [[ "${sourced_setup_paths}" == *":${setup_path}:"* ]]; then
      return 0
    fi

    set +u
    # shellcheck disable=SC1090
    source "${setup_path}"
    set -u
    sourced_setup_paths="${sourced_setup_paths}${setup_path}:"
    echo "[entrypoint] sourced ${setup_path}"
  fi
}

source_setup_if_exists "/opt/ros/${ROS_DISTRO:-humble}/setup.bash"
source_setup_if_exists "${AUTOWARE_PATH:-}/install/setup.bash"
source_setup_if_exists "${AUTOWARE_WORKSPACE:-}/install/setup.bash"
source_setup_if_exists "/home/autoware/pilot-auto/install/setup.bash"

if [[ -f /usr/local/bin/autoware-model-sync ]]; then
  bash /usr/local/bin/autoware-model-sync
fi

if [[ "${ENABLE_AGNOCAST:-0}" == "1" ]]; then
  if [[ ! -e /dev/agnocast ]]; then
    echo "[entrypoint] ERROR: ENABLE_AGNOCAST=1 but /dev/agnocast is not available." >&2
    echo "[entrypoint] Load the Agnocast kernel module on the host before starting this container." >&2
    exit 1
  fi

  export AGNOCAST_BRIDGE_MODE="${AGNOCAST_BRIDGE_MODE:-standard}"

  heaphook="/opt/ros/${ROS_DISTRO:-humble}/lib/libagnocast_heaphook.so"
  if [[ ! -e "${heaphook}" ]]; then
    heaphook="libagnocast_heaphook.so"
  fi

  if [[ ":${LD_PRELOAD:-}:" != *":${heaphook}:"* && "${LD_PRELOAD:-}" != *"libagnocast_heaphook.so"* ]]; then
    export LD_PRELOAD="${heaphook}${LD_PRELOAD:+:${LD_PRELOAD}}"
  fi

  echo "[entrypoint] ENABLE_AGNOCAST=1"
  echo "[entrypoint] AGNOCAST_BRIDGE_MODE=${AGNOCAST_BRIDGE_MODE}"
  echo "[entrypoint] LD_PRELOAD=${LD_PRELOAD}"
fi

exec "$@"
