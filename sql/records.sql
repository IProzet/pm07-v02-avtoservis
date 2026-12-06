SELECT 'clients' AS tbl, t.* FROM clients AS t WHERE id=1
UNION ALL SELECT 'cars',t.* FROM cars AS t WHERE id=1
UNION ALL SELECT 'orders',t.* FROM orders AS t WHERE id=1;
