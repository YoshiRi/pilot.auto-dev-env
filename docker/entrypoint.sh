#!/usr/bin/env bash
set -euo pipefail

echo "[entrypoint] AUTOWARE_MODE=${AUTOWARE_MODE:-unknown}"

copy_no_overwrite() {
  local src="$1"
  local dst="$2"

  if cp --help 2>/dev/null | grep -q -- '--update='; then
    cp -a --update=none "${src}/." "${dst}/"
  else
    cp -an "${src}/." "${dst}/"
  fi
}

sync_tree() {
  local label="$1"
  local enabled="$2"
  local src="$3"
  local dst="$4"
  local mode="${MLMODEL_SYNC_MODE:-copy-no-overwrite}"

  if [[ "${enabled}" != "1" ]]; then
    echo "[entrypoint] ${label} sync skipped: enabled=${enabled}"
    return 0
  fi

  if [[ -z "${src}" || -z "${dst}" ]]; then
    echo "[entrypoint] ${label} sync skipped: source or destination is empty"
    return 0
  fi

  if [[ ! -d "${src}" ]]; then
    echo "[entrypoint] ${label} sync skipped: source does not exist: ${src}"
    return 0
  fi

  echo "[entrypoint] syncing ${label}"
  echo "[entrypoint]   src=${src}"
  echo "[entrypoint]   dst=${dst}"
  echo "[entrypoint]   mode=${mode}"

  mkdir -p "${dst}"

  case "${mode}" in
    copy-no-overwrite)
      copy_no_overwrite "${src}" "${dst}"
      ;;
    rsync-no-delete)
      rsync -a --ignore-existing "${src}/" "${dst}/"
      ;;
    rsync-delete)
      rsync -a --delete "${src}/" "${dst}/"
      ;;
    *)
      echo "[entrypoint] unknown MLMODEL_SYNC_MODE: ${mode}" >&2
      exit 1
      ;;
  esac

  echo "[entrypoint] ${label} sync completed"
}

sync_model_store() {
  sync_tree \
    "model-store" \
    "${SYNC_MODEL_STORE:-1}" \
    "${MODEL_STORE_SRC:-}" \
    "${MODEL_STORE_DST:-}"
}

sync_mlmodels() {
  sync_tree \
    "ML models" \
    "${SYNC_MLMODELS:-1}" \
    "${MLMODEL_SRC:-}" \
    "${MLMODEL_DST:-}"
}

sync_model_store
sync_mlmodels

exec "$@"
