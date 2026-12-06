"""Инициализация нового выделенного стенда с локальным socket-входом root."""
import os
from pathlib import Path
import secrets
import subprocess
import sys

work = Path(__file__).resolve().parent
os.umask(0o077)
auth = work / "auth"
auth.mkdir(exist_ok=True)
root_login = ["mysql", *sys.argv[1:]]
sql = (work / "sql/grants.sql").read_text()
# Сначала подтвердить вход и убедиться, что ни один из объектов ещё не существует.
guard = """SELECT (SELECT COUNT(*) FROM information_schema.schemata
WHERE schema_name IN ('pm07_v02','pm07_v02_restore')) +
(SELECT COUNT(*) FROM mysql.user WHERE user IN
('r_pm07_admin','r_pm07_app','r_pm07_read','admin','app_user','readonly'));"""
literal_names = subprocess.check_output(root_login + ["-NBe", "SELECT @@partial_revokes"], text=True).strip()
if literal_names != "1":
    sys.exit("Этот сценарий использует точные имена БД. Требуется стенд с partial_revokes=ON.")
found = subprocess.check_output(root_login + ["-NBe", guard], text=True).strip()
if found != "0":
    sys.exit("Обнаружены ранее созданные объекты. Нужен отдельный чистый стенд.")
profiles = []
for marker, user, filename in [
    ("__ADMIN__", "admin", "client.cnf"),
    ("__APP__", "app_user", "app.cnf"),
    ("__READ__", "readonly", "read.cnf"),
]:
    password = secrets.token_hex(24)
    sql = sql.replace(marker, password)
    profiles.append((filename, f"[client]\nprotocol=TCP\nhost=127.0.0.1\nport=3306\nuser={user}\npassword={password}\n"))
for filename, content in profiles:
    path = auth / filename
    with path.open("x") as stream:
        stream.write(content)
subprocess.run(root_login, input=sql, text=True, check=True)
