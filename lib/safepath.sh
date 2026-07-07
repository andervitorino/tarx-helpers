#!/usr/bin/env bash
# Path guards shared by the tarx subcommands.

# Reject empty, absolute, parent-traversal and doubled-slash paths.
tarx_path_is_safe() {
  local path=$1
  [ -n "$path" ] || return 1
  case $path in
    /*) return 1 ;;
    ..|../*|*/..|*/../*) return 1 ;;
  esac
  case $path in
    *//*) return 1 ;;
  esac
  return 0
}

# Strip any number of leading ./ prefixes so comparisons stay stable.
tarx_clean_path() {
  local path=$1
  while [ "${path#./}" != "$path" ]; do
    path=${path#./}
  done
  printf '%s\n' "$path"
}

# Join a relative path onto a root directory after validating it.
tarx_resolve_under() {
  local root=$1 rel=$2
  tarx_path_is_safe "$rel" || return 1
  rel=$(tarx_clean_path "$rel")
  [ -n "$rel" ] || return 1
  printf '%s/%s\n' "${root%/}" "$rel"
}

# Scan a file of member names; report every unsafe entry on stderr.
tarx_check_members() {
  local list=$1 bad=0 member
  while IFS= read -r member; do
    [ -n "$member" ] || continue
    if ! tarx_path_is_safe "$member"; then
      printf 'unsafe member: %s\n' "$member" >&2
      bad=1
    fi
  done < "$list"
  return "$bad"
}
