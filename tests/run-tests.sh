#!/usr/bin/env bash
# Serves tests/good and tests/bad locally and checks aeo-check.sh results. Needs python3.
set -u
here="$(cd "$(dirname "$0")" && pwd)"; fail=0
check() { # dir port pattern expect(yes|no)
  python3 -m http.server "$2" --bind 127.0.0.1 --directory "$here/$1" >/dev/null 2>&1 &
  pid=$!
  sleep 1
  out="$(bash "$here/../scripts/aeo-check.sh" "http://127.0.0.1:$2/")"; kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
  if printf '%s\n' "$out" | grep -qE "$3"; then echo "ok   $1: $3"; else echo "FAIL $1: $3"; printf '%s\n' "$out"; fail=1; fi
}
check good 8765 '^PASS +title' ; check good 8765 '^PASS +type:Organization'; check good 8765 '^PASS +llms.txt'
check bad 8766 '^FAIL +title'; check bad 8766 '^FAIL +json-ld'; check bad 8766 '^FAIL +bot:GPTBot'; check bad 8766 '^PASS +bot:ClaudeBot'
exit $fail
