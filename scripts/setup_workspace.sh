#!/bin/bash
set -e

AUTOWARE_HOME="${AUTOWARE_HOME:-/home/autoware}"
AUTOWARE_WORKSPACE="${AUTOWARE_WORKSPACE:-${AUTOWARE_HOME}/ws}"
DEBUG_TOOLS_REPOS="${DEBUG_TOOLS_REPOS:-${AUTOWARE_WORKSPACE}/debug_tools.repos}"

echo "[1/3] Creating workspace..."
mkdir -p "${AUTOWARE_WORKSPACE}/src"
cd "${AUTOWARE_WORKSPACE}"

echo "[2/3] Importing repositories..."
vcs import src < "${DEBUG_TOOLS_REPOS}"

echo "[3/3] Installing dependencies..."
rosdep update
rosdep install --from-paths src --ignore-src -r -y
