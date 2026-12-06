-- Для отдельного стенда MySQL 8 (partial_revokes=ON). Выполняет начальный администратор.
-- setup.py подставляет случайные пароли и хранит их только в закрытых профилях.
CREATE DATABASE pm07_v02 CHARACTER SET utf8mb4;
CREATE DATABASE pm07_v02_restore CHARACTER SET utf8mb4;
CREATE ROLE 'r_pm07_admin', 'r_pm07_app', 'r_pm07_read';
GRANT ALL PRIVILEGES ON `pm07_v02`.* TO 'r_pm07_admin';
GRANT ALL PRIVILEGES ON `pm07_v02_restore`.* TO 'r_pm07_admin';
GRANT SELECT, INSERT, UPDATE, DELETE ON `pm07_v02`.* TO 'r_pm07_app';
GRANT SELECT ON `pm07_v02`.* TO 'r_pm07_read';
CREATE USER 'admin'@'localhost' IDENTIFIED BY '__ADMIN__';
CREATE USER 'app_user'@'localhost' IDENTIFIED BY '__APP__';
CREATE USER 'readonly'@'localhost' IDENTIFIED BY '__READ__';
GRANT 'r_pm07_admin' TO 'admin'@'localhost';
GRANT 'r_pm07_app' TO 'app_user'@'localhost';
GRANT 'r_pm07_read' TO 'readonly'@'localhost';
SET DEFAULT ROLE 'r_pm07_admin' TO 'admin'@'localhost';
SET DEFAULT ROLE 'r_pm07_app' TO 'app_user'@'localhost';
SET DEFAULT ROLE 'r_pm07_read' TO 'readonly'@'localhost';
