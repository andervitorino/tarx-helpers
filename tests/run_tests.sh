#!/usr/bin/env bash
# Test harness for bin/tarx. Needs only coreutils and tar.
set -euo pipefail

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TARX="$ROOT/bin/tarx"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

pass=0
fail=0

check() {
  local name=$1
  shift
  if "$@"; then
    pass=$((pass + 1))
    printf 'ok   %s\n' "$name"
  else
    fail=$((fail + 1))
    printf 'FAIL %s\n' "$name"
  fi
}

setup_tree() {
  rm -rf "$WORK/src" "$WORK/out"
  mkdir -p "$WORK/src/logs"
  printf 'GET / 200\n' > "$WORK/src/logs/access.log"
  printf 'note one\n' > "$WORK/src/notes.txt"
}

test_create() {
  setup_tree
  "$TARX" create "$WORK/one.tar.gz" "$WORK/src" . > /dev/null
  [ -s "$WORK/one.tar.gz" ]
}

test_list_ok() {
  "$TARX" list "$WORK/one.tar.gz" | grep -q 'access.log'
}

test_list_marks_safe() {
  "$TARX" list "$WORK/one.tar.gz" | grep -q '^ok     ./logs/access.log$'
}

test_extract_roundtrip() {
  "$TARX" extract "$WORK/one.tar.gz" "$WORK/out" > /dev/null
  grep -q 'GET / 200' "$WORK/out/logs/access.log"
}

test_extract_creates_dest() {
  "$TARX" extract "$WORK/one.tar.gz" "$WORK/out/nested" > /dev/null
  [ -f "$WORK/out/nested/notes.txt" ]
}

test_unsafe_member_rejected() {
  setup_tree
  tar -czf "$WORK/bad.tar.gz" -C "$WORK/src" --transform 's|^|../|' notes.txt
  local status=0
  "$TARX" extract "$WORK/bad.tar.gz" "$WORK/out" > /dev/null 2>&1 || status=$?
  [ "$status" -eq 2 ]
}

test_unsafe_create_path() {
  setup_tree
  local status=0
  "$TARX" create "$WORK/x.tar.gz" "$WORK/src" ../notes.txt > /dev/null 2>&1 || status=$?
  [ "$status" -eq 1 ]
}

test_missing_archive() {
  local status=0
  "$TARX" list "$WORK/missing.tar.gz" > /dev/null 2>&1 || status=$?
  [ "$status" -eq 1 ]
}

test_help_exits_zero() {
  "$TARX" --help > /dev/null
}

check create "test_create"
check list "test_list_ok"
check list-safe "test_list_marks_safe"
check roundtrip "test_extract_roundtrip"
check dest-created "test_extract_creates_dest"
check unsafe-member "test_unsafe_member_rejected"
check unsafe-create "test_unsafe_create_path"
check missing-archive "test_missing_archive"
check help "test_help_exits_zero"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
