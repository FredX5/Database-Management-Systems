USE BikeStores;
GO

-- Soru 1
SELECT o.order_id, o.order_date, o.order_status,
       c.first_name, c.last_name
FROM sales.orders AS o
INNER JOIN sales.customers AS c
ON o.customer_id = c.customer_id
WHERE c.state = 'TX'
AND o.store_id = 3
AND o.order_date BETWEEN '2017-01-01' AND '2017-12-31'
AND o.shipped_date IS NULL
ORDER BY o.order_date ASC;

-- Soru 2
SELECT p.product_name, b.brand_name,
       c.category_name, p.list_price
FROM production.products AS p
INNER JOIN production.brands AS b
ON p.brand_id = b.brand_id
INNER JOIN production.categories AS c
ON p.category_id = c.category_id
WHERE b.brand_name IN ('Trek', 'Sun Bicycles')
AND c.category_name LIKE '%Bike%'
AND p.list_price BETWEEN 500 AND 1000
ORDER BY b.brand_name ASC, p.list_price DESC;

-- Soru 3
SELECT o.order_id, o.order_date, p.product_name,
       oi.quantity, oi.list_price
FROM sales.orders AS o
INNER JOIN sales.order_items AS oi
ON o.order_id = oi.order_id
INNER JOIN production.products AS p
ON oi.product_id = p.product_id
INNER JOIN production.brands AS b
ON p.brand_id = b.brand_id
WHERE o.store_id = 3
AND o.order_date BETWEEN '2017-04-01' AND '2017-06-30'
AND b.brand_name = 'Sun Bicycles'
ORDER BY o.order_date ASC, o.order_id ASC;


-- Soru 4
SELECT COUNT(DISTINCT o.order_id) AS Siparis_Sayisi,
       SUM(oi.quantity) AS Toplam_Adet,
       SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS Net_Tutar
FROM sales.orders AS o
INNER JOIN sales.order_items AS oi
ON o.order_id = oi.order_id
INNER JOIN production.products AS p
ON oi.product_id = p.product_id
INNER JOIN sales.customers AS c
ON o.customer_id = c.customer_id
WHERE c.state = 'TX'
AND o.order_date BETWEEN '2016-01-01' AND '2016-12-31'
AND p.category_id = 1;


-- Soru 5
SELECT p.product_name, p.model_year,
       p.list_price, b.brand_name
FROM production.products AS p
INNER JOIN production.brands AS b
ON p.brand_id = b.brand_id
LEFT JOIN sales.order_items AS oi
ON p.product_id = oi.product_id
WHERE b.brand_name = 'Electra'
AND oi.product_id IS NULL;

-- Soru 6
SELECT b.brand_id, b.brand_name
FROM production.brands AS b
LEFT JOIN production.products AS p
ON b.brand_id = p.brand_id
AND p.model_year = 2018
WHERE p.product_id IS NULL;

-- Soru 7
SELECT o.order_id, o.customer_id, s.store_name
FROM sales.orders AS o
RIGHT JOIN sales.stores AS s
ON o.store_id = s.store_id
AND o.order_date = '2017-01-08'
ORDER BY s.store_name ASC;

-- Soru 8
SELECT c.first_name, c.last_name,
       o1.order_id AS Siparis_ID_2016,
       o1.order_date AS Siparis_Tarihi_2016,
       o2.order_id AS Siparis_ID_2017,
       o2.order_date AS Siparis_Tarihi_2017
FROM sales.orders AS o1
INNER JOIN sales.orders AS o2
ON o1.customer_id = o2.customer_id
INNER JOIN sales.customers AS c
ON o1.customer_id = c.customer_id
WHERE o1.store_id = 3
AND o2.store_id = 3
AND o1.order_date BETWEEN '2016-01-01' AND '2016-12-31'
AND o2.order_date BETWEEN '2017-01-01' AND '2017-12-31';

-- Soru 9
SELECT TOP 5 o.order_id, c.first_name, c.last_name,
       p.product_name, b.brand_name,
       oi.quantity * oi.list_price * (1 - oi.discount) AS Net_Tutar
FROM sales.order_items AS oi
INNER JOIN sales.orders AS o
ON oi.order_id = o.order_id
INNER JOIN sales.customers AS c
ON o.customer_id = c.customer_id
INNER JOIN production.products AS p
ON oi.product_id = p.product_id
INNER JOIN production.brands AS b
ON p.brand_id = b.brand_id
WHERE o.store_id = 3
AND o.order_date BETWEEN '2018-01-01' AND '2018-12-31'
ORDER BY Net_Tutar DESC;


-- Soru 10
SELECT o1.order_id, o1.order_date,
       c.first_name, c.last_name
FROM sales.orders AS o1
LEFT JOIN sales.orders AS o2
ON o1.customer_id = o2.customer_id
AND o2.order_date BETWEEN '2018-01-01' AND '2018-12-31'
INNER JOIN sales.customers AS c
ON o1.customer_id = c.customer_id
WHERE o1.store_id = 3
AND o1.order_date BETWEEN '2016-04-01' AND '2016-06-30'
AND o2.order_id IS NULL
ORDER BY o1.order_date ASC;
