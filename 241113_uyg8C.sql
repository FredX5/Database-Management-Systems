
USE BikeStores;
GO

-- Soru 1

-- 1.1 Hazirlik
CREATE TABLE sales.personel_log (
    log_id INT IDENTITY(1, 1) PRIMARY KEY,
    staff_id INT,
    ad_soyad VARCHAR(110),
    islem VARCHAR(10),
    islem_tarihi DATETIME
);

GO

-- 1.2 Trigger
CREATE TRIGGER trg_PersonelEkleme
ON sales.staffs
AFTER INSERT
AS
BEGIN
    INSERT INTO sales.personel_log
        (staff_id, ad_soyad, islem, islem_tarihi)
    SELECT staff_id,
           first_name + ' ' + last_name,
           'EKLEME',
           GETDATE()
    FROM inserted;
END;

GO

-- 1.3 Test
INSERT INTO sales.staffs
    (first_name, last_name, email, active, store_id, manager_id)
VALUES
    ('Zeynep', 'Ak', 'zeynep.ak@ogu.example', 1, 3, 7),
    ('Emre', 'Tas', 'emre.tas@ogu.example', 1, 3, 7);

-- 1.4 Kontrol
SELECT staff_id, ad_soyad, islem
FROM sales.personel_log
ORDER BY log_id;


-- Soru 2

GO

-- 2.1 Trigger
CREATE TRIGGER trg_PersonelSilme
ON sales.staffs
AFTER DELETE
AS
BEGIN
    INSERT INTO sales.personel_log
        (staff_id, ad_soyad, islem, islem_tarihi)
    SELECT staff_id,
           first_name + ' ' + last_name,
           'SILME',
           GETDATE()
    FROM deleted;
END;

GO

-- 2.2 Test
DELETE FROM sales.staffs
WHERE email LIKE '%@ogu.example';

-- 2.3 Kontrol
SELECT staff_id, ad_soyad, islem
FROM sales.personel_log
ORDER BY log_id;

-- Soru 3

-- 3.1 Hazirlik
CREATE TABLE sales.durum_log (
    log_id INT IDENTITY(1, 1) PRIMARY KEY,
    order_id INT,
    eski_durum TINYINT,
    yeni_durum TINYINT,
    degisim_tarihi DATETIME
);

GO

-- 3.2 Trigger
CREATE TRIGGER trg_DurumDegisimi
ON sales.orders
AFTER UPDATE
AS
BEGIN
    IF UPDATE(order_status)
    BEGIN
        INSERT INTO sales.durum_log
            (order_id, eski_durum, yeni_durum, degisim_tarihi)
        SELECT i.order_id,
               d.order_status,
               i.order_status,
               GETDATE()
        FROM inserted AS i
        INNER JOIN deleted AS d
            ON i.order_id = d.order_id
        WHERE i.order_status <> d.order_status;
    END;
END;

GO

-- 3.3 Test
UPDATE sales.orders
SET order_status = 2
WHERE order_id IN (1481, 1483, 1489);

UPDATE sales.orders
SET order_status = order_status
WHERE order_id = 1490;

-- 3.4 Kontrol
SELECT order_id, eski_durum, yeni_durum
FROM sales.durum_log
ORDER BY log_id;


-- Soru 4

GO

-- 4.1 Trigger
CREATE TRIGGER trg_IndirimKontrol
ON sales.order_items
AFTER INSERT, UPDATE
AS
BEGIN
    IF EXISTS (
        SELECT *
        FROM inserted
        WHERE discount < 0 OR discount > 0.50
    )
    BEGIN
        THROW 50010, 'Gecersiz indirim orani.', 1;
    END;
END;

GO

-- 4.2 Test
UPDATE sales.order_items
SET discount = 0.15
WHERE order_id = 1490 AND item_id = 1;

BEGIN TRY
    UPDATE sales.order_items
    SET discount = 0.60
    WHERE order_id = 1490;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS Hata_No;
END CATCH;

-- 4.3 Kontrol
SELECT item_id, discount
FROM sales.order_items
WHERE order_id = 1490
ORDER BY item_id;


-- Soru 5

-- 5.1 Hazirlik
INSERT INTO sales.customers
    (first_name, last_name, email)
VALUES
    ('Deneme', 'Musteri', 'deneme.musteri@ogu.example');

GO

-- 5.2 Trigger
CREATE TRIGGER trg_MusteriSilme
ON sales.customers
INSTEAD OF DELETE
AS
BEGIN
    IF EXISTS (
        SELECT *
        FROM deleted AS d
        INNER JOIN sales.orders AS o
            ON d.customer_id = o.customer_id
    )
    BEGIN
        THROW 50012, 'Siparisi olan musteri silinemez.', 1;
    END
    ELSE
    BEGIN
        DELETE FROM sales.customers
        WHERE customer_id IN (
            SELECT customer_id
            FROM deleted
        );
    END;
END;

GO

-- 5.3 Test
DELETE FROM sales.customers
WHERE email = 'deneme.musteri@ogu.example';

BEGIN TRY
    DELETE FROM sales.customers
    WHERE customer_id = 1;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS Hata_No;
END CATCH;

-- 5.4 Kontrol
SELECT COUNT(*) AS Musteri_Sayisi,
    (SELECT COUNT(*)
     FROM sales.orders
     WHERE customer_id = 1) AS Musteri1_Siparis
FROM sales.customers;


-- Soru 6

-- 6.1 Hazirlik
INSERT INTO sales.orders
    (customer_id, order_status, order_date,
     required_date, store_id, staff_id)
VALUES
    (1, 1, '2026-12-15', '2026-12-22', 3, 8);

-- 6.2 Once
SELECT product_id, quantity
FROM production.stocks
WHERE store_id = 3 AND product_id IN (10, 11);

GO

-- 6.3 Trigger
CREATE TRIGGER trg_KalemStokDusur
ON sales.order_items
AFTER INSERT
AS
BEGIN
    UPDATE s
    SET s.quantity = s.quantity - t.toplam_adet
    FROM production.stocks AS s
    INNER JOIN (
        SELECT o.store_id,
               i.product_id,
               SUM(i.quantity) AS toplam_adet
        FROM inserted AS i
        INNER JOIN sales.orders AS o
            ON i.order_id = o.order_id
        GROUP BY o.store_id, i.product_id
    ) AS t
        ON s.store_id = t.store_id
        AND s.product_id = t.product_id;
END;

GO

-- 6.4 Test
INSERT INTO sales.order_items
    (order_id, item_id, product_id,
     quantity, list_price, discount)
VALUES
    (1616, 1, 10, 4, 1549.00, 0),
    (1616, 2, 11, 1, 1680.99, 0);

-- 6.5 Sonra
SELECT product_id, quantity
FROM production.stocks
WHERE store_id = 3 AND product_id IN (10, 11);

-- Soru 7

-- 7.1 Once
SELECT s.product_id, s.quantity
FROM production.stocks AS s
INNER JOIN sales.order_items AS i
    ON s.product_id = i.product_id
WHERE i.order_id = 1490 AND s.store_id = 1
ORDER BY s.product_id;

GO

-- 7.2 Trigger
CREATE TRIGGER trg_KalemAdetDegisimi
ON sales.order_items
AFTER UPDATE
AS
BEGIN
    IF UPDATE(quantity)
    BEGIN
        UPDATE s
        SET s.quantity = s.quantity - t.fark
        FROM production.stocks AS s
        INNER JOIN (
            SELECT o.store_id,
                   i.product_id,
                   SUM(i.quantity - d.quantity) AS fark
            FROM inserted AS i
            INNER JOIN deleted AS d
                ON i.order_id = d.order_id
                AND i.item_id = d.item_id
            INNER JOIN sales.orders AS o
                ON i.order_id = o.order_id
            GROUP BY o.store_id, i.product_id
        ) AS t
            ON s.store_id = t.store_id
            AND s.product_id = t.product_id;
    END;
END;

GO

-- 7.3 Test
UPDATE sales.order_items
SET quantity = quantity + 2
WHERE order_id = 1490 AND item_id = 1;

UPDATE sales.order_items
SET quantity = quantity - 1
WHERE order_id = 1490 AND item_id = 2;

-- 7.4 Sonra
SELECT s.product_id, s.quantity
FROM production.stocks AS s
INNER JOIN sales.order_items AS i
    ON s.product_id = i.product_id
WHERE i.order_id = 1490 AND s.store_id = 1
ORDER BY s.product_id;

-- Soru 8

GO

-- 8.1 Trigger
CREATE TRIGGER trg_KalemFiyatKontrol
ON sales.order_items
AFTER INSERT
AS
BEGIN
    IF EXISTS (
        SELECT *
        FROM inserted AS i
        INNER JOIN production.products AS p
            ON i.product_id = p.product_id
        WHERE i.list_price < p.list_price / 2
    )
    BEGIN
        THROW 50011, 'Gecersiz liste fiyati.', 1;
    END;
END;

GO

-- 8.2 Test
INSERT INTO sales.order_items
    (order_id, item_id, product_id,
     quantity, list_price, discount)
VALUES
    (1490, 4, 10, 1, 1549.00, 0);

BEGIN TRY
    INSERT INTO sales.order_items
        (order_id, item_id, product_id,
         quantity, list_price, discount)
    VALUES
        (1490, 5, 11, 1, 1.00, 0);
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS Hata_No,
        (SELECT COUNT(*)
         FROM sales.order_items
         WHERE order_id = 1490) AS Kalem_Sayisi;
END CATCH;


-- Soru 9

-- 9.1 Hazirlik
CREATE TABLE production.kategori_urun_ozet (
    category_id INT PRIMARY KEY,
    urun_sayisi INT
);

INSERT INTO production.kategori_urun_ozet
SELECT category_id, COUNT(*)
FROM production.products
GROUP BY category_id;

GO

-- 9.2 Trigger
CREATE TRIGGER trg_KategoriUrunOzet
ON production.products
AFTER INSERT, DELETE
AS
BEGIN
    UPDATE z
    SET z.urun_sayisi = z.urun_sayisi + i.adet
    FROM production.kategori_urun_ozet AS z
    INNER JOIN (
        SELECT category_id, COUNT(*) AS adet
        FROM inserted
        GROUP BY category_id
    ) AS i
        ON z.category_id = i.category_id;

    INSERT INTO production.kategori_urun_ozet
        (category_id, urun_sayisi)
    SELECT i.category_id, COUNT(*)
    FROM inserted AS i
    WHERE NOT EXISTS (
        SELECT *
        FROM production.kategori_urun_ozet AS z
        WHERE z.category_id = i.category_id
    )
    GROUP BY i.category_id;

    UPDATE z
    SET z.urun_sayisi = z.urun_sayisi - d.adet
    FROM production.kategori_urun_ozet AS z
    INNER JOIN (
        SELECT category_id, COUNT(*) AS adet
        FROM deleted
        GROUP BY category_id
    ) AS d
        ON z.category_id = d.category_id;
END;

GO

-- 9.3 Test
INSERT INTO production.products
    (product_name, brand_id, category_id,
     model_year, list_price)
VALUES
    ('Deneme Bisiklet 1', 2, 1, 2026, 300),
    ('Deneme Bisiklet 2', 9, 5, 2026, 3500);

DELETE FROM production.products
WHERE product_name = 'Deneme Bisiklet 2';

-- 9.4 Kontrol
SELECT z.category_id, z.urun_sayisi,
    (SELECT COUNT(*)
     FROM production.products AS p
     WHERE p.category_id = z.category_id) AS Gercek
FROM production.kategori_urun_ozet AS z
ORDER BY z.category_id;



-- Soru 10

-- 10.1 Hazirlik
CREATE TABLE production.stok_uyari (
    store_id INT,
    product_id INT,
    PRIMARY KEY (store_id, product_id)
);

GO

-- 10.2 Trigger
CREATE TRIGGER trg_StokUyari
ON production.stocks
AFTER UPDATE
AS
BEGIN
    IF UPDATE(quantity)
    BEGIN
        INSERT INTO production.stok_uyari
            (store_id, product_id)
        SELECT i.store_id, i.product_id
        FROM inserted AS i
        WHERE i.quantity <= 1
        AND NOT EXISTS (
            SELECT *
            FROM production.stok_uyari AS u
            WHERE u.store_id = i.store_id
            AND u.product_id = i.product_id
        );

        DELETE u
        FROM production.stok_uyari AS u
        INNER JOIN inserted AS i
            ON u.store_id = i.store_id
            AND u.product_id = i.product_id
        WHERE i.quantity > 1;
    END;
END;

GO

-- 10.3 Test
UPDATE production.stocks
SET quantity = 1
WHERE store_id = 1 AND product_id IN (1, 2, 3);

UPDATE production.stocks
SET quantity = 0
WHERE store_id = 1 AND product_id = 1;

UPDATE production.stocks
SET quantity = 6
WHERE store_id = 1 AND product_id = 2;

-- 10.4 Kontrol
SELECT store_id, product_id
FROM production.stok_uyari
ORDER BY store_id, product_id;
