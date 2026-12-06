SELECT 'clients' AS tbl, COUNT(*) AS n, SUM(id) AS sum_id, SUM(amount) AS sum_amount FROM clients
UNION ALL SELECT 'cars',COUNT(*),SUM(id),SUM(amount) FROM cars
UNION ALL SELECT 'orders',COUNT(*),SUM(id),SUM(amount) FROM orders;
SELECT * FROM access_probe ORDER BY id;
