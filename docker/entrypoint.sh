#!/usr/bin/env bash
set -euo pipefail

echo "[entrypoint] AUTOWARE_MODE=${AUTOWARE_MODE:-unknown}"
echo "[entrypoint] AUTOWARE_IMAGE_REF=${AUTOWARE_IMAGE_REF:-unknown}"
echo "[entrypoint] ROS_DISTRO=${ROS_DISTRO:-unknown}"
echo "[entrypoint] CUDA_VERSION=${CUDA_VERSION:-unknown}"

if [[ -f /usr/local/bin/autoware-model-sync ]]; then
  bash /usr/local/bin/autoware-model-sync
fi

exec "$@"
