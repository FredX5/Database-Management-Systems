USE BikeStores;
GO

-- Soru 1
CREATE OR ALTER PROCEDURE usp_MagazaAzStok
    @magaza_adi VARCHAR(255)
AS
BEGIN
    SELECT p.product_name,
           p.model_year,
           s.quantity
    FROM production.products AS p
    INNER JOIN production.stocks AS s
        ON p.product_id = s.product_id
    INNER JOIN sales.stores AS m
        ON s.store_id = m.store_id
    WHERE m.store_name = @magaza_adi
        AND s.quantity < 3
    ORDER BY s.quantity ASC, p.product_name ASC;
END;
GO

EXEC usp_MagazaAzStok 'Rowlett Bikes';


GO
-- Soru 2

CREATE OR ALTER PROCEDURE usp_EyaletDurumOzeti
    @eyalet VARCHAR(25),
    @yil INT = 2017
AS
BEGIN
    SELECT o.order_status,
           COUNT(*) AS Siparis_Sayisi
    FROM sales.orders AS o
    INNER JOIN sales.customers AS c
        ON o.customer_id = c.customer_id
    WHERE c.state = @eyalet
        AND o.order_date >= DATEFROMPARTS(@yil, 1, 1)
        AND o.order_date < DATEFROMPARTS(@yil + 1, 1, 1)
    GROUP BY o.order_status
    ORDER BY o.order_status ASC;
END;
GO

EXEC usp_EyaletDurumOzeti 'TX';
EXEC usp_EyaletDurumOzeti 'TX', 2018;
GO

-- Soru 3
CREATE OR ALTER PROCEDURE usp_KategoriYilOzeti
    @kategori_id INT,
    @yil INT,
    @toplam_adet INT OUTPUT,
    @net_ciro DECIMAL(12, 2) OUTPUT
AS
BEGIN
    SELECT
        @toplam_adet = ISNULL(SUM(i.quantity), 0),
        @net_ciro = ISNULL(SUM(i.quantity * i.list_price * (1 - i.discount)), 0)
    FROM sales.order_items AS i
    INNER JOIN production.products AS p
        ON i.product_id = p.product_id
    INNER JOIN sales.orders AS o
        ON i.order_id = o.order_id
    WHERE p.category_id = @kategori_id
        AND o.order_date >= DATEFROMPARTS(@yil, 1, 1)
        AND o.order_date < DATEFROMPARTS(@yil + 1, 1, 1);
END;
GO

DECLARE @a1 INT, @n1 DECIMAL(12, 2),
        @a2 INT, @n2 DECIMAL(12, 2);

EXEC usp_KategoriYilOzeti 6, 2017, @a1 OUTPUT, @n1 OUTPUT;
EXEC usp_KategoriYilOzeti 7, 2016, @a2 OUTPUT, @n2 OUTPUT;

SELECT @a1 AS Adet_6_2017,
       @n1 AS Net_6_2017,
       @a2 AS Adet_7_2016,
       @n2 AS Net_7_2016;

       GO
-- Soru 4
CREATE OR ALTER PROCEDURE usp_SiparisDurumGuncelle
    @siparis_id INT,
    @yeni_durum TINYINT
AS
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM sales.orders
        WHERE order_id = @siparis_id
    )
        RETURN 1;

    IF @yeni_durum NOT BETWEEN 1 AND 4
        OR @yeni_durum IS NULL
        RETURN 2;

    UPDATE sales.orders
    SET order_status = @yeni_durum
    WHERE order_id = @siparis_id;

    RETURN 0;
END;
GO

DECLARE @r1 INT, @r2 INT, @r3 INT;

EXEC @r1 = usp_SiparisDurumGuncelle 1600, 2;
EXEC @r2 = usp_SiparisDurumGuncelle 99999, 2;
EXEC @r3 = usp_SiparisDurumGuncelle 1601, 7;

SELECT @r1 AS Kod1, @r2 AS Kod2, @r3 AS Kod3;

SELECT order_id, order_status
FROM sales.orders
WHERE order_id IN (1600, 1601);


GO
-- Soru 5
CREATE OR ALTER PROCEDURE usp_MagazaEkle
    @magaza_adi VARCHAR(255),
    @email VARCHAR(255),
    @sehir VARCHAR(255),
    @eyalet VARCHAR(10),
    @yeni_id INT OUTPUT
AS
BEGIN
    IF EXISTS (
        SELECT 1
        FROM sales.stores
        WHERE store_name = @magaza_adi
    )
    BEGIN
        THROW 50001, 'Bu magaza zaten mevcut.', 1;
    END;

    INSERT INTO sales.stores
        (store_name, email, city, state)
    VALUES
        (@magaza_adi, @email, @sehir, @eyalet);

    SET @yeni_id = SCOPE_IDENTITY();
END;
GO

-- Test 1
DECLARE @id INT;

EXEC usp_MagazaEkle 'Eskisehir Bikes',
    'eskisehir@bikes.shop', 'Eskisehir',
    'ES', @id OUTPUT;

SELECT @id AS Yeni_Id;
GO

-- Test 2
BEGIN TRY
    DECLARE @id INT;

    EXEC usp_MagazaEkle 'Baldwin Bikes',
        'x@bikes.shop', 'Baldwin',
        'NY', @id OUTPUT;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS Hata_No;
END CATCH;
GO
-- Soru 6
CREATE OR ALTER PROCEDURE usp_MagazaStokArtir
    @magaza_id INT,
    @kategori_id INT,
    @adet INT,
    @etkilenen INT OUTPUT
AS
BEGIN
   IF @adet IS NULL OR @adet <= 0 OR @adet > 100
    BEGIN
        THROW 50002, 'Gecersiz stok miktari.', 1;
    END;

    UPDATE s
    SET s.quantity = s.quantity + @adet
    FROM production.stocks AS s
    INNER JOIN production.products AS p
        ON s.product_id = p.product_id
    WHERE s.store_id = @magaza_id
        AND p.category_id = @kategori_id;

    SET @etkilenen = @@ROWCOUNT;
END;
GO

-- Test 1
DECLARE @e INT;

EXEC usp_MagazaStokArtir 3, 4, 10, @e OUTPUT;

SELECT @e AS Etkilenen;
GO

-- Test 2
BEGIN TRY
    DECLARE @e INT;

    EXEC usp_MagazaStokArtir 3, 4, 0, @e OUTPUT;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS Hata_No;
END CATCH;

GO
-- Soru 7
CREATE OR ALTER PROCEDURE usp_MarkaSatisRaporu
    @kategori_id INT = NULL,
    @yil INT = NULL
AS
BEGIN
    SELECT b.brand_name,
           COUNT(DISTINCT o.order_id) AS Siparis_Sayisi,
           SUM(i.quantity * i.list_price * (1 - i.discount)) AS Net_Ciro
    FROM production.brands AS b
    INNER JOIN production.products AS p
        ON b.brand_id = p.brand_id
    INNER JOIN sales.order_items AS i
        ON p.product_id = i.product_id
    INNER JOIN sales.orders AS o
        ON i.order_id = o.order_id
    WHERE (@kategori_id IS NULL
           OR p.category_id = @kategori_id)
        AND (@yil IS NULL
             OR (o.order_date >= DATEFROMPARTS(@yil, 1, 1)
             AND o.order_date < DATEFROMPARTS(@yil + 1, 1, 1)))
    GROUP BY b.brand_name
    ORDER BY Net_Ciro DESC;
END;
GO

-- Test 1
EXEC usp_MarkaSatisRaporu;

-- Test 2
EXEC usp_MarkaSatisRaporu @kategori_id = 6;

-- Test 3
EXEC usp_MarkaSatisRaporu @yil = 2017;

GO
-- Soru 8
CREATE OR ALTER PROCEDURE usp_PersonelPerformans
    @yil INT,
    @min_siparis INT = 40
AS
BEGIN
    SELECT s.first_name,
           s.last_name,
           COUNT(DISTINCT o.order_id) AS Siparis_Sayisi,
           SUM(i.quantity * i.list_price * (1 - i.discount)) AS Net_Ciro,
           CASE
               WHEN SUM(i.quantity * i.list_price * (1 - i.discount)) >= 1000000
                   THEN 'Yuksek'
               WHEN SUM(i.quantity * i.list_price * (1 - i.discount)) >= 250000
                   THEN 'Orta'
               ELSE 'Dusuk'
           END AS Duzey
    FROM sales.staffs AS s
    INNER JOIN sales.orders AS o
        ON s.staff_id = o.staff_id
    INNER JOIN sales.order_items AS i
        ON o.order_id = i.order_id
    WHERE o.order_date >= DATEFROMPARTS(@yil, 1, 1)
        AND o.order_date < DATEFROMPARTS(@yil + 1, 1, 1)
    GROUP BY s.staff_id, s.first_name, s.last_name
    HAVING COUNT(DISTINCT o.order_id) >= @min_siparis
    ORDER BY Net_Ciro DESC;

    RETURN @@ROWCOUNT;
END;
GO

-- Test
DECLARE @n INT;

EXEC @n = usp_PersonelPerformans 2017;

SELECT @n AS Satir_Sayisi;


GO
-- Soru 9
CREATE OR ALTER PROCEDURE usp_SiparisReddet
    @siparis_id INT,
    @iade_adet INT OUTPUT
AS
BEGIN
    DECLARE @magaza_id INT;
    DECLARE @durum TINYINT;

    BEGIN TRY
        BEGIN TRAN;

        SELECT @magaza_id = store_id,
               @durum = order_status
        FROM sales.orders WITH (UPDLOCK, HOLDLOCK)
        WHERE order_id = @siparis_id;

        IF @magaza_id IS NULL
        BEGIN
            THROW 50003, 'Siparis bulunamadi.', 1;
        END;

        IF @durum <> 1
        BEGIN
            THROW 50004, 'Siparis beklemede degil.', 1;
        END;

        UPDATE s
        SET s.quantity = s.quantity + i.toplam
        FROM production.stocks AS s
        INNER JOIN (
            SELECT product_id, SUM(quantity) AS toplam
            FROM sales.order_items
            WHERE order_id = @siparis_id
            GROUP BY product_id
        ) AS i
            ON s.product_id = i.product_id
        WHERE s.store_id = @magaza_id;

        SELECT @iade_adet = ISNULL(SUM(quantity), 0)
        FROM sales.order_items
        WHERE order_id = @siparis_id;

        UPDATE sales.orders
        SET order_status = 3
        WHERE order_id = @siparis_id;

        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;

        THROW;
    END CATCH;
END;
GO

-- Once
SELECT s.product_id, s.quantity
FROM production.stocks AS s
INNER JOIN sales.order_items AS i
    ON s.product_id = i.product_id
WHERE i.order_id = 1498 AND s.store_id = 1;

-- Test 1
DECLARE @a INT;

EXEC usp_SiparisReddet 1498, @a OUTPUT;

SELECT @a AS Iade_Adet, order_status
FROM sales.orders
WHERE order_id = 1498;

-- Sonra
SELECT s.product_id, s.quantity
FROM production.stocks AS s
INNER JOIN sales.order_items AS i
    ON s.product_id = i.product_id
WHERE i.order_id = 1498 AND s.store_id = 1;
GO

-- Test 2
BEGIN TRY
    DECLARE @a INT;

    EXEC usp_SiparisReddet 1490, @a OUTPUT;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS Hata_No;
END CATCH;
GO
-- Soru 10
CREATE OR ALTER PROCEDURE usp_StokTransfer
    @kaynak_magaza INT,
    @hedef_magaza INT,
    @urun_id INT,
    @adet INT,
    @kalan INT OUTPUT
AS
BEGIN
    DECLARE @mevcut_stok INT;

    BEGIN TRY
        BEGIN TRAN;

        IF @kaynak_magaza = @hedef_magaza
        BEGIN
            THROW 50006, 'Kaynak ve hedef magaza ayni.', 1;
        END;

        SELECT @mevcut_stok = quantity
        FROM production.stocks WITH (UPDLOCK, HOLDLOCK)
        WHERE store_id = @kaynak_magaza
            AND product_id = @urun_id;

        IF @mevcut_stok IS NULL
            OR @mevcut_stok < @adet
            OR @adet <= 0
            OR @adet IS NULL
        BEGIN
            THROW 50005, 'Yetersiz stok veya gecersiz adet.', 1;
        END;

        UPDATE production.stocks
        SET quantity = quantity - @adet
        WHERE store_id = @kaynak_magaza
            AND product_id = @urun_id;

        IF EXISTS (
            SELECT 1
            FROM production.stocks WITH (UPDLOCK, HOLDLOCK)
            WHERE store_id = @hedef_magaza
                AND product_id = @urun_id
        )
        BEGIN
            UPDATE production.stocks
            SET quantity = quantity + @adet
            WHERE store_id = @hedef_magaza
                AND product_id = @urun_id;
        END
        ELSE
        BEGIN
            INSERT INTO production.stocks
                (store_id, product_id, quantity)
            VALUES
                (@hedef_magaza, @urun_id, @adet);
        END;

        SELECT @kalan = quantity
        FROM production.stocks
        WHERE store_id = @kaynak_magaza
            AND product_id = @urun_id;

        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;

        THROW;
    END CATCH;
END;
GO

-- Hazirlik
DELETE FROM production.stocks
WHERE store_id = 3 AND product_id = 10;

-- Test 1
DECLARE @k INT;

EXEC usp_StokTransfer 1, 3, 10, 4, @k OUTPUT;

SELECT @k AS Kalan;

-- Kontrol
SELECT store_id, quantity
FROM production.stocks
WHERE product_id = 10
ORDER BY store_id;
GO

-- Test 2
BEGIN TRY
    DECLARE @k INT;

    EXEC usp_StokTransfer 1, 3, 10, 1000, @k OUTPUT;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS Hata_No,
           (SELECT quantity
            FROM production.stocks
            WHERE store_id = 3
                AND product_id = 10) AS Hedef_Stok;
END CATCH;