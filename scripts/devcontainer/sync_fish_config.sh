#!/usr/bin/env bash
set -euo pipefail

source_dir="${HOST_FISH_CONFIG_DIR:-/mnt/host-fish-config}"
home_dir="${HOME:-/home/aw}"
target_dir="${home_dir}/.config/fish"

if [[ ! -d "${source_dir}" ]]; then
  exit 0
fi

if [[ ! -f "${source_dir}/config.fish" && ! -d "${source_dir}/functions" && ! -d "${source_dir}/conf.d" ]]; then
  echo "[devcontainer] fish config sync skipped: no fish config found at ${source_dir}" >&2
  exit 0
fi

mkdir -p "${target_dir}"

if [[ ! -w "${target_dir}" ]]; then
  echo "[devcontainer] fish config sync skipped: target is not writable: ${target_dir}" >&2
  exit 0
fi

rsync -a --delete \
  --exclude '.git/' \
  --exclude 'fish_variables' \
  "${source_dir}/" \
  "${target_dir}/"

mkdir -p "${target_dir}/conf.d"
cat >"${target_dir}/conf.d/00_devcontainer_ros_setup.fish" <<'EOF'
set -q ROS_DISTRO; or set -gx ROS_DISTRO humble

set -l ros_setup "/opt/ros/$ROS_DISTRO/setup.bash"
if test -f "$ros_setup"; and test -f "$HOME/.config/fish/functions/bass.fish"
    bass source "$ros_setup"
end
EOF
