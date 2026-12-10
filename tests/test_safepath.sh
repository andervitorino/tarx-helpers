#!/usr/bin/env bash
# Unit checks for the path guards in lib/safepath.sh.
set -euo pipefail

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
# shellcheck source=../lib/safepath.sh
. "$ROOT/lib/safepath.sh"

fails=0

expect_reject() {
  local path=$1
  if tarx_path_is_safe "$path"; then
    printf 'unexpected accept: %s\n' "$path" >&2
    fails=$((fails + 1))
  fi
}

expect_accept() {
  local path=$1
  if ! tarx_path_is_safe "$path"; then
    printf 'unexpected reject: %s\n' "$path" >&2
    fails=$((fails + 1))
  fi
}

expect_reject ""
expect_reject "/etc/passwd"
expect_reject "../up.txt"
expect_reject "logs/../../up.txt"
expect_reject "logs//access.log"
expect_accept "logs/access.log"
expect_accept "./logs/access.log"

joined=$(tarx_resolve_under "/tmp/out" "./logs/access.log")
[ "$joined" = "/tmp/out/logs/access.log" ] || fails=$((fails + 1))

if tarx_resolve_under "/tmp/out" "../escape"; then
  fails=$((fails + 1))
fi

printf '%d safepath failures\n' "$fails"
[ "$fails" -eq 0 ]
