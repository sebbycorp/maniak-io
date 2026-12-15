#!/usr/bin/env bash
# Lesson 2.5: a SQLite database stores request logs.
# Usage: verify.sh [your-config.yaml]
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl python3
cfg="$(config_arg "$(cd "$(dirname "$0")" && pwd)/end/config.yaml" "${1:-}")"
run="$WORK/run"; mkdir -p "$run/data"

start_echo 8000
start_agw "$cfg" "$run"
info "Database"
grep -q 'request log database schema is ready' "$WORK/agw.log" && pass "the gateway initialized the request log database" || fail "no database: add config.database.url and restart"
db="$(find "$run" -name '*.db' | head -1)"
if [[ -n "$db" ]]; then
  tables="$(python3 -c 'import sqlite3,sys; print(" ".join(r[0] for r in sqlite3.connect(sys.argv[1]).execute("select name from sqlite_master where type=\"table\"")))' "$db")"
  for t in request_logs request_log_payloads budget_usage; do
    [[ " $tables " == *" $t "* ]] && pass "table $t" || fail "missing table $t"
  done
else
  fail "no .db file was created next to where the gateway started"
fi
if command -v "$AGCTL_BIN" >/dev/null; then
  "$AGCTL_BIN" standalone logs >/dev/null 2>&1 && pass "agctl standalone logs works (it fails without a database)" || fail "agctl standalone logs failed"
fi
finish
