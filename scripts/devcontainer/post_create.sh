#!/usr/bin/env bash
set -euo pipefail

workspace="${AUTOWARE_WORKSPACE:-/home/aw/autoware}"

bash /opt/pilot-auto-dev-env/scripts/devcontainer/sync_fish_config.sh

mkdir -p \
  "${workspace}/src" \
  "${workspace}/build" \
  "${workspace}/install" \
  "${workspace}/log"

if command -v ccache >/dev/null 2>&1; then
  ccache --set-config cache_dir="${CCACHE_DIR:-/home/aw/.ccache}" >/dev/null
fi

colcon_defaults_dir="${COLCON_HOME:-${HOME:-/home/aw}/.colcon}"
colcon_defaults="${colcon_defaults_dir}/defaults.yaml"
mkdir -p "${colcon_defaults_dir}"

if [[ ! -e "${colcon_defaults}" ]]; then
  cat >"${colcon_defaults}" <<'EOF'
build:
  cmake-args:
    - -DCMAKE_C_COMPILER_LAUNCHER=ccache
    - -DCMAKE_CXX_COMPILER_LAUNCHER=ccache
    - -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
EOF
elif ! grep -q 'CMAKE_CXX_COMPILER_LAUNCHER=ccache' "${colcon_defaults}"; then
  echo "Warning: ${colcon_defaults} already exists; ccache compiler launcher was not added." >&2
fi

if [[ -d "${workspace}/build" && ! -e "${workspace}/compile_commands.json" ]]; then
  ln -s build/compile_commands.json "${workspace}/compile_commands.json" 2>/dev/null || true
fi
