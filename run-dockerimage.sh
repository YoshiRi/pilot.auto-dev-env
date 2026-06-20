#!/bin/bash
set -euo pipefail

# --- Usage ---
usage() {
  echo "Usage: $0 [image_name] [--no-agnocast]"
  echo "  image_name        : Docker image name. If omitted, select with fzf."
  echo "  --no-agnocast     : Start autoware_no_agnocast instead of autoware"
  exit "${1:-1}"
}

require_command() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Error: '$1' is required." >&2
    exit 1
  fi
}

choose_image() {
  require_command fzf

  local images selected
  if ! images="$(
    docker images --format '{{.Repository}}:{{.Tag}}\t{{.ID}}\t{{.CreatedSince}}\t{{.Size}}' \
      | awk -F'\t' '$1 !~ /^<none>:/ && $1 !~ /:<none>$/ { print }'
  )"; then
    echo "Error: failed to list Docker images." >&2
    exit 1
  fi

  if [ -z "$images" ]; then
    echo "No tagged Docker images found." >&2
    exit 1
  fi

  selected="$(
    printf '%s\n' "$images" \
      | fzf --prompt="Select Docker image: " --height=40% --layout=reverse --border
  )" || {
    echo "No image selected. Exit."
    exit 1
  }

  printf '%s\n' "$selected" | cut -f1
}

# --- サービス切り替え ---
require_command docker

image=""
service="autoware"  # default
while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help)
      usage 0
      ;;
    --no-agnocast)
      service="autoware_no_agnocast"
      ;;
    --*)
      echo "Unknown option: $1"
      usage
      ;;
    *)
      if [ -n "$image" ]; then
        echo "Unexpected argument: $1"
        usage
      fi
      image="$1"
      ;;
  esac
  shift
done

if [ -z "$image" ]; then
  image="$(choose_image)"
fi

# --- CYCLONEDDS_URI 確認 ---
if [ -z "${CYCLONEDDS_URI:-}" ]; then
  echo "❌ Error: CYCLONEDDS_URI is not set."
  echo "Please export: CYCLONEDDS_URI=file:///path/to/cyclonedds.xml"
  exit 1
fi

# --- DDS_PATH 抽出 ---
dds_path=$(echo "$CYCLONEDDS_URI" | sed 's|^file://||')

echo "🚀 Starting Autoware via docker compose"
echo "  Image: ${image}"
echo "  Service: ${service}"
echo "  CYCLONEDDS_URI: ${CYCLONEDDS_URI}"
echo "  DDS_PATH: ${dds_path}"

# --- compose 環境変数設定 ---
export IMAGE_NAME="$image"
export DDS_PATH="$dds_path"

# --- 古いコンテナを消してから起動（必須） ---
docker compose down --remove-orphans

# --- 起動 ---
docker compose run --rm -it "$service"
