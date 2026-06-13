#!/usr/bin/env bash
# shellcheck shell=bash
# Delivery helpers for eval-done: backend probing, clipping, and send.

notify_have() {
  command -v "$1" >/dev/null 2>&1
}

notify_pick_backend() {
  local requested="${1:-auto}"
  case "$requested" in
    notify-send|osascript|terminal)
      printf '%s' "$requested"
      return 0
      ;;
  esac
  if notify_have notify-send; then
    printf 'notify-send'
  elif notify_have osascript; then
    printf 'osascript'
  else
    printf 'terminal'
  fi
}

notify_clip() {
  local text="$1"
  local limit="${2:-5}"
  printf '%s\n' "$text" | head -n "$limit"
}

notify_safe_applescript() {
  local text="$1"
  # AppleScript string literals break on double quotes; single quotes are safe.
  printf '%s' "$text" | tr '"' "'"
}

notify_send() {
  local backend="$1"
  local title="$2"
  local body="$3"
  local urgency="${4:-normal}"
  local timeout="${5:-8}"
  local dry_run="${6:-0}"

  if [ "$dry_run" -eq 1 ]; then
    printf '[dry-run:%s] %s\n%s\n' "$backend" "$title" "$body"
    return 0
  fi

  case "$backend" in
    notify-send)
      notify-send -u "$urgency" -t "$((timeout * 1000))" "$title" "$body"
      ;;
    osascript)
      local safe_title safe_body
      safe_title="$(notify_safe_applescript "$title")"
      safe_body="$(notify_safe_applescript "$body")"
      osascript -e "display notification \"$safe_body\" with title \"$safe_title\""
      ;;
    terminal)
      printf '\a[%s] %s\n%s\n' "$(date +%H:%M:%S)" "$title" "$body"
      ;;
    *)
      printf 'eval-done: unknown backend: %s\n' "$backend" >&2
      return 2
      ;;
  esac
}
