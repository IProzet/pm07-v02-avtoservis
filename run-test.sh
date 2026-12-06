#!/usr/bin/env bash
set -Eeuo pipefail
umask 077
WORK="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$WORK/config-test.env"
mkdir -p "$WORK/out" "$WORK/backups" "$WORK/logs"
LOG="$WORK/logs/run.log"
STAMP="$(date +%Y%m%d_%H%M%S)"
log() { printf '%s [%s] %s\n' "$(date -Is)" "$1" "$2" >> "$LOG"; }
trap 'rc=$?; log ERROR "exit=$rc"; exit "$rc"' ERR

db_query() {
    "$CLIENT" --defaults-file="$AUTH" --batch --raw --skip-column-names \
        --database="$DB" --execute="$1"
}
dump_db() {
    "$DUMP" --defaults-file="$AUTH" --single-transaction --no-tablespaces \
        --set-gtid-purged=OFF --default-character-set=utf8mb4 --result-file="$1" "$DB"
}
run_task() {
    available=$(df -Pk "$WORK/check02-missing" | awk 'NR==2 {print $4}')
    test -n "$available"
    printf '%s available_kib=%s\n' "$(date -Is)" "$available" >> "$WORK/out/disk.log"
    if (( available < 3627341 )); then log WARN "Проверка тестового порога"; fi
}
log INFO "START db=$DB"
started_ms=$(date +%s%3N)
run_task
finished_ms=$(date +%s%3N)
log INFO "elapsed_ms=$((finished_ms - started_ms))"
log INFO "END result=OK"
exit 0
