#!/usr/bin/env bash
set -euo pipefail

workspace="${AUTOWARE_WORKSPACE:-/home/aw/autoware}"

mkdir -p \
  "${workspace}/src" \
  "${workspace}/build" \
  "${workspace}/install" \
  "${workspace}/log"

if command -v ccache >/dev/null 2>&1; then
  ccache --set-config cache_dir="${CCACHE_DIR:-/home/aw/.ccache}" >/dev/null
fi

if [[ -d "${workspace}/build" && ! -e "${workspace}/compile_commands.json" ]]; then
  ln -s build/compile_commands.json "${workspace}/compile_commands.json" 2>/dev/null || true
fi
