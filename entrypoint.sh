#!/bin/bash
set -uo pipefail

status=0

if [ -n "${INPUT_USER:-}" ]; then
  echo "Running Paleoplay (Steam) for ${INPUT_USER}"
  steam_args=(
    --user "${INPUT_USER}"
    --tinify-api-key "${INPUT_TINIFY_API_KEY:-}"
    --steam-api-key "${INPUT_STEAM_API_KEY:-}"
    --max-images "${INPUT_MAX_IMAGES:-100}"
  )
  if [ -n "${INPUT_IGDB_CLIENT_ID:-}" ] && [ -n "${INPUT_IGDB_CLIENT_SECRET:-}" ]; then
    steam_args+=(
      --igdb-client-id "${INPUT_IGDB_CLIENT_ID}"
      --igdb-client-secret "${INPUT_IGDB_CLIENT_SECRET}"
    )
  fi
  /paleoplay post "${steam_args[@]}" || status=$?
  echo "Syncing Steam playtime for ${INPUT_USER}"
  playtime_args=(
    --user "${INPUT_USER}"
    --steam-api-key "${INPUT_STEAM_API_KEY:-}"
    --sync-games
  )
  if [ -n "${INPUT_IGDB_CLIENT_ID:-}" ] && [ -n "${INPUT_IGDB_CLIENT_SECRET:-}" ]; then
    playtime_args+=(
      --igdb-client-id "${INPUT_IGDB_CLIENT_ID}"
      --igdb-client-secret "${INPUT_IGDB_CLIENT_SECRET}"
    )
  fi
  /paleoplay playtime "${playtime_args[@]}" || status=$?
  echo "Syncing Steam achievements for ${INPUT_USER}"
  /paleoplay achievements --user "${INPUT_USER}" --steam-api-key "${INPUT_STEAM_API_KEY:-}" || status=$?
fi

android_dir="${INPUT_ANDROID_DIR:-}"

if [ -n "${INPUT_RCLONE_SOURCE:-}" ]; then
  android_dir="${android_dir:-/tmp/paleoplay-android-inbox}"
  mkdir -p "${android_dir}"

  rclone_args=()
  if [ -n "${INPUT_RCLONE_CONFIG:-}" ]; then
    rclone_conf="/tmp/paleoplay-rclone.conf"
    printf '%s\n' "${INPUT_RCLONE_CONFIG}" > "${rclone_conf}"
    chmod 600 "${rclone_conf}"
    rclone_args+=(--config "${rclone_conf}")
  elif [ -n "${INPUT_RCLONE_GDRIVE_TOKEN:-}" ]; then
    export RCLONE_CONFIG_GDRIVE_TYPE="drive"
    export RCLONE_CONFIG_GDRIVE_TOKEN="${INPUT_RCLONE_GDRIVE_TOKEN}"
  fi

  echo "Syncing Android screenshots from ${INPUT_RCLONE_SOURCE} to ${android_dir}"
  if ! rclone copy "${rclone_args[@]}" "${INPUT_RCLONE_SOURCE}" "${android_dir}"; then
    # Record the failure but keep going, so the Takeout and usage steps still run.
    echo "Failed to sync Android screenshots via rclone; skipping Android posts" >&2
    status=1
    skip_android=true
  fi
fi

if [ -n "${android_dir}" ] && [ "${skip_android:-false}" != "true" ]; then
  echo "Running Paleoplay (Android) on ${android_dir}"
  android_args=(
    --dir "${android_dir}"
    --igdb-client-id "${INPUT_IGDB_CLIENT_ID:-}"
    --igdb-client-secret "${INPUT_IGDB_CLIENT_SECRET:-}"
    --overrides "${INPUT_ANDROID_OVERRIDES:-android-overrides.yaml}"
    --max-images "${INPUT_MAX_IMAGES:-100}"
  )
  if [ -n "${INPUT_TINIFY_API_KEY:-}" ]; then
    android_args+=(--tinify-api-key "${INPUT_TINIFY_API_KEY}")
  fi
  if [ "${INPUT_DRY_RUN:-false}" = "true" ]; then
    android_args+=(--dry-run)
  fi
  if [ "${INPUT_INCLUDE_TODAY:-false}" = "true" ]; then
    android_args+=(--include-today)
  fi

  /paleoplay android "${android_args[@]}" || status=$?
fi

if [ -n "${INPUT_RCLONE_TAKEOUT_SOURCE:-}" ]; then
  takeout_dir="/tmp/paleoplay-takeout"
  mkdir -p "${takeout_dir}"

  rclone_args=()
  if [ -n "${INPUT_RCLONE_CONFIG:-}" ]; then
    rclone_conf="/tmp/paleoplay-rclone.conf"
    printf '%s\n' "${INPUT_RCLONE_CONFIG}" > "${rclone_conf}"
    chmod 600 "${rclone_conf}"
    rclone_args+=(--config "${rclone_conf}")
  elif [ -n "${INPUT_RCLONE_GDRIVE_TOKEN:-}" ]; then
    export RCLONE_CONFIG_GDRIVE_TYPE="drive"
    export RCLONE_CONFIG_GDRIVE_TOKEN="${INPUT_RCLONE_GDRIVE_TOKEN}"
  fi

  echo "Syncing Google Takeout archives from ${INPUT_RCLONE_TAKEOUT_SOURCE} to ${takeout_dir}"
  if rclone copy --include "takeout-*.zip" "${rclone_args[@]}" "${INPUT_RCLONE_TAKEOUT_SOURCE}" "${takeout_dir}"; then
    takeout_args=(
      --dir "${takeout_dir}"
      --overrides "${INPUT_ANDROID_OVERRIDES:-android-overrides.yaml}"
    )
    if [ -n "${INPUT_IGDB_CLIENT_ID:-}" ] && [ -n "${INPUT_IGDB_CLIENT_SECRET:-}" ]; then
      takeout_args+=(
        --igdb-client-id "${INPUT_IGDB_CLIENT_ID}"
        --igdb-client-secret "${INPUT_IGDB_CLIENT_SECRET}"
      )
    fi
    /paleoplay takeout "${takeout_args[@]}" || status=$?
  else
    echo "Failed to sync Google Takeout archives via rclone" >&2
    status=1
  fi
fi

if [ -n "${INPUT_RCLONE_USAGE_SOURCE:-}" ]; then
  usage_dir="/tmp/paleoplay-android-usage"
  mkdir -p "${usage_dir}"

  rclone_args=()
  if [ -n "${INPUT_RCLONE_CONFIG:-}" ]; then
    rclone_conf="/tmp/paleoplay-rclone.conf"
    printf '%s\n' "${INPUT_RCLONE_CONFIG}" > "${rclone_conf}"
    chmod 600 "${rclone_conf}"
    rclone_args+=(--config "${rclone_conf}")
  elif [ -n "${INPUT_RCLONE_GDRIVE_TOKEN:-}" ]; then
    export RCLONE_CONFIG_GDRIVE_TYPE="drive"
    export RCLONE_CONFIG_GDRIVE_TOKEN="${INPUT_RCLONE_GDRIVE_TOKEN}"
  fi

  echo "Syncing Android daily usage from ${INPUT_RCLONE_USAGE_SOURCE} to ${usage_dir}"
  if rclone copy --include "usage-*.json" "${rclone_args[@]}" "${INPUT_RCLONE_USAGE_SOURCE}" "${usage_dir}"; then
    usage_args=(
      --dir "${usage_dir}"
      --overrides "${INPUT_ANDROID_OVERRIDES:-android-overrides.yaml}"
    )
    if [ -n "${INPUT_IGDB_CLIENT_ID:-}" ] && [ -n "${INPUT_IGDB_CLIENT_SECRET:-}" ]; then
      usage_args+=(
        --igdb-client-id "${INPUT_IGDB_CLIENT_ID}"
        --igdb-client-secret "${INPUT_IGDB_CLIENT_SECRET}"
      )
    fi
    /paleoplay android-usage "${usage_args[@]}" || status=$?
  else
    echo "Failed to sync Android daily usage via rclone" >&2
    status=1
  fi
fi

if [ -z "${INPUT_USER:-}" ] && [ -z "${android_dir}" ] && [ -z "${INPUT_RCLONE_TAKEOUT_SOURCE:-}" ] && [ -z "${INPUT_RCLONE_USAGE_SOURCE:-}" ]; then
  echo "No source configured: set 'user' for Steam and/or 'android_dir'/'rclone_source' for Android." >&2
  exit 1
fi

exit "${status}"
