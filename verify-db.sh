#!/bin/bash
set -Eeuo pipefail
umask 077
cd -- "$(dirname -- "$0")"
work=$PWD
mkdir -p evidence
db=pm07_v02
restore=pm07_v02_restore
client() {
    local profile=$1 database=$2
    shift 2
    /usr/bin/mysql --defaults-file="$work/auth/$profile.cnf" --database="$database" "$@"
}
who='SELECT DATABASE() AS db, CURRENT_USER() AS account, CURRENT_ROLE() AS active_role;'
tablecheck() { client client "$1" --batch --raw < sql/checks.sql; }
records() { client client "$1" --batch --raw < sql/records.sql; }
# Выполнять на созданной пустой базе один раз.
test "$(client client "$db" -NBe 'SHOW TABLES' | wc -l)" -eq 0
client client "$db" < input.sql
{
    client client "$db" -Be 'SELECT VERSION() AS version, DATABASE() AS db;'
    client client "$db" -Be "$who"
    tablecheck "$db"
} > evidence/01-cli.txt
{
    echo 'admin: CREATE TABLE check_admin; DROP TABLE check_admin'
    client client "$db" -Be "$who CREATE TABLE check_admin (id INT); SHOW TABLES LIKE 'check_admin'; DROP TABLE check_admin;"
    echo "admin DDL exit=$?"
    echo 'app_user: INSERT 9001/20; UPDATE value=30; SELECT; DELETE'
    client app "$db" -Be "$who INSERT INTO access_probe VALUES(9001,20); UPDATE access_probe SET value=30 WHERE id=9001; SELECT * FROM access_probe WHERE id=9001; DELETE FROM access_probe WHERE id=9001;"
    echo "app_user CRUD exit=$?"
    client read "$db" -Be "$who SELECT * FROM access_probe;"
} > evidence/03-roles.txt
deny() {
    local profile=$1 stmt=$2 label=$3 code=$4 rc=0 output
    client "$profile" "$db" -Be "$who"
    echo "$label"
    output=$(client "$profile" "$db" -e "$stmt" 2>&1) || rc=$?
    echo "$output"
    echo "client_exit=$rc"
    test "$rc" -ne 0
    [[ "$output" == *"ERROR $code "* ]]
}
{
    deny read 'INSERT INTO access_probe VALUES (9002,20)' 'INSERT INTO access_probe VALUES (9002,20)' 1142
    deny read 'DELETE FROM access_probe WHERE id=1' 'DELETE FROM access_probe WHERE id=1' 1142
    client read "$db" -Be 'SELECT * FROM access_probe'
} > evidence/04-read-denied.txt
{
    deny app 'CREATE TABLE forbidden_app(id INT)' 'CREATE TABLE forbidden_app(id INT)' 1142
    deny app "CREATE USER 'forbidden_probe'@'localhost' IDENTIFIED BY RANDOM PASSWORD" "CREATE USER 'forbidden_probe'@'localhost' IDENTIFIED BY RANDOM PASSWORD" 1227
} > evidence/05-app-denied.txt
tablecheck "$db" > evidence/rows-before.txt
records "$db" > evidence/records-before.txt
test "$(client client "$restore" -NBe 'SHOW TABLES' | wc -l)" -eq 0
{
    echo "source=$db destination=$work/manual.sql"
    /usr/bin/mysqldump --defaults-file="$work/auth/client.cnf" --single-transaction --no-tablespaces \
      --set-gtid-purged=OFF --default-character-set=utf8mb4 --result-file="$work/manual.sql" "$db"
    echo "mysqldump exit=$?"
    stat -c '%n %s bytes' manual.sql
    sha256sum manual.sql > manual.sql.sha256
    cat manual.sql.sha256
    sha256sum -c manual.sql.sha256
} > evidence/06-backup.txt
{
    echo "target=$restore initial_tables=0"
    client client "$restore" < manual.sql
    echo "restore exit=$?"
    tablecheck "$restore" > evidence/rows-after.txt
    records "$restore" > evidence/records-after.txt
    diff -u evidence/rows-before.txt evidence/rows-after.txt
    echo "aggregates_and_probe_diff=$?"
    diff -u evidence/records-before.txt evidence/records-after.txt
    echo "records_diff=$?"
} > evidence/08-restore.txt
