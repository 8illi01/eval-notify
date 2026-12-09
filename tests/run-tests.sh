#!/usr/bin/env bash
set -uo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# shellcheck source=../lib/config.sh
. "$ROOT_DIR/lib/config.sh"
# shellcheck source=../lib/notify.sh
. "$ROOT_DIR/lib/notify.sh"

pass=0
fail=0

check() {
  local desc="$1"
  local expected="$2"
  local actual="$3"
  if [ "$expected" = "$actual" ]; then
    pass=$((pass + 1))
  else
    fail=$((fail + 1))
    printf 'FAIL %s\n  expected: %s\n  actual:   %s\n' "$desc" "$expected" "$actual"
  fi
}

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

cat > "$tmp_dir/sample.toml" <<'TOML'
[notify]
backend = "terminal"
timeout_seconds = 12
TOML

config_load "$tmp_dir/sample.toml"
check "backend parsed" "terminal" "$(config_get CONFIG_NOTIFY_BACKEND auto)"
check "integer parsed" "12" "$(config_int CONFIG_NOTIFY_TIMEOUT_SECONDS 8)"
check "missing key falls back" "3" "$(config_int CONFIG_RUN_SUMMARY_LINES 3)"
check "non numeric falls back" "5" "$(config_int CONFIG_NOTIFY_BACKEND 5)"

check "explicit backend wins" "osascript" "$(notify_pick_backend osascript)"
check "auto probes without path" "terminal" "$(PATH=/nonexistent; notify_pick_backend auto)"

printf 'epoch 1 loss 2.5\nepoch 2 loss 1.1\n' > "$tmp_dir/run.log"
dry="$("$ROOT_DIR/bin/eval-done" --config "$tmp_dir/sample.toml" --log "$tmp_dir/run.log" --status 0 --dry-run)"
case "$dry" in
  *"dry-run:terminal"*) pass=$((pass + 1)) ;;
  *) fail=$((fail + 1)); printf 'FAIL dry-run backend line\n%s\n' "$dry" ;;
esac
case "$dry" in
  *"status: ok"*) pass=$((pass + 1)) ;;
  *) fail=$((fail + 1)); printf 'FAIL dry-run status line\n%s\n' "$dry" ;;
esac
case "$dry" in
  *"loss 1.1"*) pass=$((pass + 1)) ;;
  *) fail=$((fail + 1)); printf 'FAIL summary line\n%s\n' "$dry" ;;
esac

interrupted="$("$ROOT_DIR/bin/eval-done" --config "$tmp_dir/sample.toml" --log "$tmp_dir/run.log" --status 130 --dry-run)"
case "$interrupted" in
  *"status: interrupted"*) pass=$((pass + 1)) ;;
  *) fail=$((fail + 1)); printf 'FAIL interrupted status line\n%s\n' "$interrupted" ;;
esac

failed="$("$ROOT_DIR/bin/eval-done" --config "$tmp_dir/sample.toml" --log "$tmp_dir/run.log" --status 7 --dry-run)"
case "$failed" in
  *"status: failed (7)"*) pass=$((pass + 1)) ;;
  *) fail=$((fail + 1)); printf 'FAIL failed status line\n%s\n' "$failed" ;;
esac

"$ROOT_DIR/bin/eval-done" --config "$tmp_dir/sample.toml" --log "$tmp_dir/missing.log" --dry-run >/dev/null 2>&1
check "missing log exit code" "3" "$?"

printf '%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
