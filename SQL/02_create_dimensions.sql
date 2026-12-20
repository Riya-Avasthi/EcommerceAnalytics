
USE EcommerceAnalytics;
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.schemas WHERE name = 'dw'
)
    EXEC('CREATE SCHEMA dw');
GO

------------------------------------------------------------
-- 1. CUSTOMER DIMENSION
-- Grain: One row per customer_id
------------------------------------------------------------

IF OBJECT_ID('dw.dim_customer', 'U') IS NULL
BEGIN
    CREATE TABLE dw.dim_customer
    (
        customer_key INT IDENTITY(1,1) PRIMARY KEY,
        customer_id NVARCHAR(50) NOT NULL UNIQUE,
        customer_unique_id NVARCHAR(50),
        customer_zip_code_prefix NVARCHAR(10),
        customer_city NVARCHAR(100),
        customer_state NVARCHAR(10)
    );
END;
GO

------------------------------------------------------------
-- 2. PRODUCT DIMENSION
-- Grain: One row per product_id
------------------------------------------------------------

IF OBJECT_ID('dw.dim_product', 'U') IS NULL
BEGIN
    CREATE TABLE dw.dim_product
    (
        product_key INT IDENTITY(1,1) PRIMARY KEY,
        product_id NVARCHAR(50) NOT NULL UNIQUE,
        product_category_name NVARCHAR(100),
        product_category_english NVARCHAR(100),
        product_name_length INT,
        product_description_length INT,
        product_photos_qty INT,
        product_weight_g DECIMAL(18,2),
        product_length_cm DECIMAL(18,2),
        product_height_cm DECIMAL(18,2),
        product_width_cm DECIMAL(18,2)
    );
END;
GO

------------------------------------------------------------
-- 3. SELLER DIMENSION
-- Grain: One row per seller_id
------------------------------------------------------------

IF OBJECT_ID('dw.dim_seller', 'U') IS NULL
BEGIN
    CREATE TABLE dw.dim_seller
    (
        seller_key INT IDENTITY(1,1) PRIMARY KEY,
        seller_id NVARCHAR(50) NOT NULL UNIQUE,
        seller_zip_code_prefix NVARCHAR(10),
        seller_city NVARCHAR(100),
        seller_state NVARCHAR(10)
    );
END;
GO

------------------------------------------------------------
-- 4. DATE DIMENSION
-- Grain: One row per calendar date
------------------------------------------------------------

IF OBJECT_ID('dw.dim_date', 'U') IS NULL
BEGIN
    CREATE TABLE dw.dim_date
    (
        date_key INT PRIMARY KEY,
        full_date DATE NOT NULL UNIQUE,
        calendar_year INT,
        calendar_quarter INT,
        month_number INT,
        month_name NVARCHAR(20),
        year_month CHAR(7),
        day_of_month INT,
        day_name NVARCHAR(20),
        day_of_week INT,
        is_weekend BIT
    );
END;
GO

------------------------------------------------------------
-- 5. REMOVE PREVIOUS UNKNOWN RECORDS
-- Run only when fact tables are empty.
------------------------------------------------------------

DELETE FROM dw.dim_customer WHERE customer_key = 0;
DELETE FROM dw.dim_product  WHERE product_key = 0;
DELETE FROM dw.dim_seller   WHERE seller_key = 0;
DELETE FROM dw.dim_date     WHERE date_key = 0;
GO

------------------------------------------------------------
-- 6. VALIDATION
------------------------------------------------------------

SELECT 'dim_customer' AS table_name, COUNT(*) AS total_records
FROM dw.dim_customer

UNION ALL
SELECT 'dim_product', COUNT(*) FROM dw.dim_product

UNION ALL
SELECT 'dim_seller', COUNT(*) FROM dw.dim_seller

UNION ALL
SELECT 'dim_date', COUNT(*) FROM dw.dim_date;
GO
