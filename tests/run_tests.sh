#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PFWD="${ROOT}/bin/pfwd"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
REG="${TMP}/registry.json"

fail() {
  echo "FAIL: $1" >&2
  exit 1
}

assert_contains() {
  case "$1" in
    *"$2"*) ;;
    *) fail "$3" ;;
  esac
}

"$PFWD" --registry "$REG" add --name pg --local 15432 --remote-port 5432 >/dev/null
"$PFWD" --registry "$REG" add --name redis --local 16379 --remote-port 6379 --proto tcp >/dev/null

out="$("$PFWD" --registry "$REG" list)"
assert_contains "$out" "pg" "list should include pg"
assert_contains "$out" "redis" "list should include redis"

set +e
out="$("$PFWD" --registry "$REG" add --name clash --local 15432 --remote-port 9999 2>&1)"
status=$?
set -e
[[ "$status" -eq 3 ]] || fail "duplicate local port should exit 3"
assert_contains "$out" "local port in use" "duplicate should report conflict"

set +e
out="$("$PFWD" --registry "$REG" check --local 15432 2>&1)"
status=$?
set -e
[[ "$status" -eq 3 ]] || fail "check should exit 3 on conflict"
assert_contains "$out" "conflict" "check should report conflict"

"$PFWD" --registry "$REG" remove --name redis >/dev/null
out="$("$PFWD" --registry "$REG" list)"
case "$out" in
  *redis*) fail "redis should be removed" ;;
esac

python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$REG"

echo "ok"
