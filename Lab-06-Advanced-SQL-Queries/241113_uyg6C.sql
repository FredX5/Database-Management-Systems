USE BikeStores;
GO

-- Soru 1
SELECT brand_id,
       COUNT(*) AS Urun_Sayisi,
       AVG(list_price) AS Ortalama_Fiyat,
       MIN(list_price) AS En_Dusuk,
       MAX(list_price) AS En_Yuksek
FROM production.products
WHERE model_year = 2018
GROUP BY brand_id
ORDER BY Urun_Sayisi DESC;

-- Soru 2

SELECT c.category_name,
       SUM(s.quantity) AS Toplam_Stok,
       COUNT(s.product_id) AS Urun_Sayisi
FROM production.stocks AS s
INNER JOIN production.products AS p
    ON s.product_id = p.product_id
INNER JOIN production.categories AS c
    ON p.category_id = c.category_id
WHERE s.store_id = 3
GROUP BY c.category_name
ORDER BY Toplam_Stok DESC;


-- Soru 3

SELECT city,
       COUNT(*) AS Musteri_Sayisi,
       COUNT(phone) AS Telefonu_Olan
FROM sales.customers
WHERE state = 'NY'
GROUP BY city
HAVING COUNT(*) >= 13
ORDER BY Musteri_Sayisi DESC;


-- Soru 4

SELECT s.store_name,
       c.category_name,
       SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS Net_Ciro
FROM sales.orders AS o
INNER JOIN sales.order_items AS oi
    ON o.order_id = oi.order_id
INNER JOIN production.products AS p
    ON oi.product_id = p.product_id
INNER JOIN production.categories AS c
    ON p.category_id = c.category_id
INNER JOIN sales.stores AS s
    ON o.store_id = s.store_id
WHERE YEAR(o.order_date) = 2018
GROUP BY s.store_name, c.category_name
HAVING SUM(oi.quantity * oi.list_price * (1 - oi.discount)) > 90000
ORDER BY Net_Ciro DESC;


-- Soru 5

SELECT st.first_name,
       st.last_name,
       COUNT(DISTINCT o.order_id) AS Siparis_Sayisi,
       ISNULL(SUM(oi.quantity * oi.list_price * (1 - oi.discount)), 0) AS Net_Ciro
FROM sales.staffs AS st
LEFT JOIN sales.orders AS o
    ON st.staff_id = o.staff_id
    AND YEAR(o.order_date) = 2018
LEFT JOIN sales.order_items AS oi
    ON o.order_id = oi.order_id
GROUP BY st.staff_id, st.first_name, st.last_name
ORDER BY st.staff_id;


-- Soru 6

SELECT CASE
           WHEN p.list_price < 400 THEN 'Ekonomik'
           WHEN p.list_price < 800 THEN 'Orta'
           ELSE 'Ust'
       END AS Segment,
       COUNT(*) AS Urun_Sayisi,
       AVG(p.list_price) AS Ortalama_Fiyat
FROM production.products AS p
INNER JOIN production.brands AS b
    ON p.brand_id = b.brand_id
WHERE b.brand_name = 'Sun Bicycles'
GROUP BY CASE
             WHEN p.list_price < 400 THEN 'Ekonomik'
             WHEN p.list_price < 800 THEN 'Orta'
             ELSE 'Ust'
         END;

-- Soru 7

SELECT p.product_name,
       p.model_year,
       p.list_price
FROM production.products AS p
WHERE p.category_id = 4
AND NOT EXISTS (
    SELECT 1
    FROM sales.order_items AS oi
    INNER JOIN sales.orders AS o
        ON oi.order_id = o.order_id
    WHERE oi.product_id = p.product_id
    AND o.store_id = 3
);

-- Soru 8

SELECT first_name,
       last_name,
       email,
       'Musteri' AS Tur
FROM sales.customers
WHERE city = 'Rowlett'

UNION

SELECT first_name,
       last_name,
       email,
       'Personel' AS Tur
FROM sales.staffs
WHERE store_id = 3

ORDER BY last_name;


-- Soru 9

SELECT c.category_name,
       COUNT(*) AS Urun_Sayisi,
       AVG(p.list_price) AS Ortalama_Fiyat
FROM production.products AS p
INNER JOIN production.categories AS c
    ON p.category_id = c.category_id
WHERE p.model_year = 2018
GROUP BY c.category_name
HAVING AVG(p.list_price) > (
    SELECT AVG(list_price)
    FROM production.products
    WHERE model_year = 2018
);

-- Soru 10

-- 10.1
CREATE TABLE sales.marka_satis_ozeti (
    marka_adi VARCHAR(255),
    toplam_adet INT,
    net_ciro DECIMAL(12, 2)
);

-- 10.2
INSERT INTO sales.marka_satis_ozeti
    (marka_adi, toplam_adet, net_ciro)
SELECT b.brand_name,
       SUM(oi.quantity),
       SUM(oi.quantity * oi.list_price * (1 - oi.discount))
FROM sales.orders AS o
INNER JOIN sales.order_items AS oi
    ON o.order_id = oi.order_id
INNER JOIN production.products AS p
    ON oi.product_id = p.product_id
INNER JOIN production.brands AS b
    ON p.brand_id = b.brand_id
WHERE o.store_id = 3
AND YEAR(o.order_date) = 2018
GROUP BY b.brand_name;

-- 10.3
SELECT * FROM sales.marka_satis_ozeti
ORDER BY net_ciro DESC;
       SUM(oi.quantity * oi.list_price * (1 - oi.discount))
FROM sales.orders AS o
INNER JOIN sales.order_items AS oi
    ON o.order_id = oi.order_id
INNER JOIN production.products AS p
    ON oi.product_id = p.product_id
INNER JOIN production.brands AS b
    ON p.brand_id = b.brand_id
WHERE o.store_id = 3
AND YEAR(o.order_date) = 2018
GROUP BY b.brand_name;

-- 10.3 Verilen
SELECT * FROM sales.marka_satis_ozeti
ORDER BY net_ciro DESC;