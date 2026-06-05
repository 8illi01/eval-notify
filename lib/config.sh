#!/usr/bin/env bash
# shellcheck shell=bash
# Flat TOML reader for eval-notify: sections, string values, integers.

config_trim() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "$value"
}

config_strip_comment() {
  local line="$1"
  case "$line" in
    \#*) printf '' ; return 0 ;;
  esac
  printf '%s' "${line%%#*}"
}

config_key_name() {
  local section="$1"
  local key="$2"
  local upper_section upper_key
  upper_section="$(printf '%s' "$section" | tr '[:lower:]' '[:upper:]' | tr '.-' '__')"
  upper_key="$(printf '%s' "$key" | tr '[:lower:]' '[:upper:]' | tr '.-' '__')"
  printf 'CONFIG_%s_%s' "$upper_section" "$upper_key"
}

config_load() {
  local file="$1"
  if [ ! -f "$file" ]; then
    return 1
  fi
  local section=""
  local line key value name
  while IFS= read -r line || [ -n "$line" ]; do
    line="$(config_strip_comment "$line")"
    line="$(config_trim "$line")"
    [ -n "$line" ] || continue
    case "$line" in
      \[*\])
        section="$(config_trim "${line#[}")"
        section="${section%]}"
        continue
        ;;
      *=*) ;;
      *) continue ;;
    esac
    key="$(config_trim "${line%%=*}")"
    value="$(config_trim "${line#*=}")"
    value="${value%\"}"
    value="${value#\"}"
    [ -n "$key" ] || continue
    name="$(config_key_name "$section" "$key")"
    export "${name}=${value}"
  done < "$file"
  return 0
}

config_get() {
  local name="$1"
  local fallback="${2-}"
  local value
  eval "value=\"\${${name}-}\""
  if [ -z "$value" ]; then
    printf '%s' "$fallback"
    return 0
  fi
  printf '%s' "$value"
}

config_int() {
  local name="$1"
  local fallback="$2"
  local value
  value="$(config_get "$name" "$fallback")"
  case "$value" in
    ''|*[!0-9]*)
      printf '%s' "$fallback"
      ;;
    *)
      printf '%s' "$value"
      ;;
  esac
}
