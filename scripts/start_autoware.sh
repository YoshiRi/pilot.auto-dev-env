#!/bin/bash
set -e

ROS_DISTRO="${ROS_DISTRO:-humble}"
AUTOWARE_HOME="${AUTOWARE_HOME:-/home/autoware}"
AUTOWARE_WORKSPACE="${AUTOWARE_WORKSPACE:-${AUTOWARE_HOME}/ws}"

source "/opt/ros/${ROS_DISTRO}/setup.bash"
source "${AUTOWARE_WORKSPACE}/install/setup.bash"

echo "[*] Starting Autoware session..."
exec bash
