#!/usr/bin/env bash
# Applies migrations 01-12 to a throwaway local PostgreSQL and runs the rule tests.
# Usage: bash supabase/tests/run.sh   (set PGBIN if PostgreSQL is elsewhere)
set -e
PGBIN="${PGBIN:-/c/Program Files/PostgreSQL/18/bin}"
HERE="$(cd "$(dirname "$0")" && pwd)"
DATA="$(mktemp -d)/pg"
PORT=55433
"$PGBIN/initdb" -D "$DATA" -U postgres -A trust -E UTF8 >/dev/null
"$PGBIN/pg_ctl" -D "$DATA" -o "-p $PORT -h 127.0.0.1" -l "$DATA.log" -w start >/dev/null
trap '"$PGBIN/pg_ctl" -D "$DATA" -m immediate stop >/dev/null' EXIT
run() { "$PGBIN/psql" -h 127.0.0.1 -p $PORT -U postgres -d postgres -v ON_ERROR_STOP=1 -q "$@"; }
run -f "$HERE/supabase_stub.sql"
for f in "$HERE"/../migrations/*.sql; do
  echo "applying $(basename "$f")"
  # pg_cron is not available locally; cron.schedule is stubbed
  sed 's/^create extension if not exists pg_cron;/-- pg_cron stubbed/' "$f" | run
done
echo "re-applying 07-12 (must be repeatable except publication lines)"
for f in "$HERE"/../migrations/{07,08,09,10,11,12}_*.sql; do
  sed 's/^alter publication supabase_realtime add table.*;$/-- already published/' "$f" | run
done
run -f "$HERE/rules_test.sql" -o /dev/null
