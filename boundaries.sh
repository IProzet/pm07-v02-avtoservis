#!/bin/bash
set -eu
cd -- "$(dirname -- "$0")"
mkdir -p evidence logs
# Зафиксировать состояние до изменения порога и обеспечить стабильный тестовый путь.
bash ./run.sh
read -r _ measurement < <(tail -1 out/disk.log)
available=${measurement#available_kib=}
threshold=$(( available + 1 ))
cp -- config.env config-test.env
sed -e 's@/config.env@/config-test.env@' \
    -e "s/available < 1048576/available < $threshold/" \
    -e 's/Свободно менее 1 GiB/Проверка тестового порога/' run.sh > run-test.sh
before=$(wc -l < logs/run.log)
bash ./run-test.sh
rc=$?
{ echo "reference_kib=$available test_threshold_kib=$threshold"; tail -1 out/disk.log
  tail -n "+$((before+1))" logs/run.log; echo "exit=$rc"; } > evidence/warn.txt
grep -q '\[WARN\]' evidence/warn.txt
test "$rc" -eq 0
cp run-test.sh run-warn.sh
test ! -e "$PWD/check02-missing"
sed -i 's@df -Pk "$WORK"@df -Pk "$WORK/check02-missing"@' run-test.sh
before=$(wc -l < logs/run.log)
rows=$(wc -l < out/disk.log)
rc=0
bash ./run-test.sh > evidence/error.txt 2>&1 || rc=$?
{ tail -n "+$((before+1))" logs/run.log; echo "exit=$rc"
  echo "disk.log rows: $rows -> $(wc -l < out/disk.log)"; } >> evidence/error.txt
test "$rc" -ne 0
grep -q '\[ERROR\]' evidence/error.txt
test "$rows" -eq "$(wc -l < out/disk.log)"
