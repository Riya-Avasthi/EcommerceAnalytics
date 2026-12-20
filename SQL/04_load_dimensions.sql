
USE EcommerceAnalytics;
GO

------------------------------------------------------------
-- 1. LOAD CUSTOMER DIMENSION
------------------------------------------------------------

CREATE OR ALTER PROCEDURE dw.load_dim_customer
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dw.dim_customer
    (
        customer_id,
        customer_unique_id,
        customer_zip_code_prefix,
        customer_city,
        customer_state
    )
    SELECT
        s.customer_id,
        s.customer_unique_id,
        s.customer_zip_code_prefix,
        s.customer_city,
        s.customer_state
    FROM stg.customers s
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dw.dim_customer d
        WHERE d.customer_id = s.customer_id
    );
END;
GO

------------------------------------------------------------
-- 2. LOAD PRODUCT DIMENSION
------------------------------------------------------------

CREATE OR ALTER PROCEDURE dw.load_dim_product
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dw.dim_product
    (
        product_id,
        product_category_name,
        product_category_english,
        product_name_length,
        product_description_length,
        product_photos_qty,
        product_weight_g,
        product_length_cm,
        product_height_cm,
        product_width_cm
    )
    SELECT
        p.product_id,
        p.product_category_name,
        t.product_category_name_english,
        p.product_name_lenght,
        p.product_description_lenght,
        p.product_photos_qty,
        p.product_weight_g,
        p.product_length_cm,
        p.product_height_cm,
        p.product_width_cm
    FROM stg.products p
    LEFT JOIN stg.category_translation t
        ON p.product_category_name = t.product_category_name
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dw.dim_product d
        WHERE d.product_id = p.product_id
    );
END;
GO

------------------------------------------------------------
-- 3. LOAD SELLER DIMENSION
------------------------------------------------------------

CREATE OR ALTER PROCEDURE dw.load_dim_seller
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dw.dim_seller
    (
        seller_id,
        seller_zip_code_prefix,
        seller_city,
        seller_state
    )
    SELECT
        s.seller_id,
        s.seller_zip_code_prefix,
        s.seller_city,
        s.seller_state
    FROM stg.sellers s
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dw.dim_seller d
        WHERE d.seller_id = s.seller_id
    );
END;
GO

------------------------------------------------------------
-- 4. LOAD DATE DIMENSION
-- Generate continuous dates between source minimum
-- and maximum dates.
------------------------------------------------------------

CREATE OR ALTER PROCEDURE dw.load_dim_date
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @MinDate DATE;
    DECLARE @MaxDate DATE;

    SELECT
        @MinDate = MIN(dt),
        @MaxDate = MAX(dt)
    FROM
    (
        SELECT CAST(order_purchase_timestamp AS DATE) AS dt
        FROM stg.orders

        UNION ALL

        SELECT CAST(order_approved_at AS DATE)
        FROM stg.orders

        UNION ALL

        SELECT CAST(order_delivered_carrier_date AS DATE)
        FROM stg.orders

        UNION ALL

        SELECT CAST(order_delivered_customer_date AS DATE)
        FROM stg.orders

        UNION ALL

        SELECT CAST(order_estimated_delivery_date AS DATE)
        FROM stg.orders

        UNION ALL

        SELECT CAST(review_creation_date AS DATE)
        FROM stg.reviews

        UNION ALL

        SELECT CAST(review_answer_timestamp AS DATE)
        FROM stg.reviews

        UNION ALL

        SELECT CAST(shipping_limit_date AS DATE)
        FROM stg.order_items
    ) dates
    WHERE dt IS NOT NULL;

    IF @MinDate IS NOT NULL
    BEGIN

        ;WITH DateSeries AS
        (
            SELECT @MinDate AS full_date

            UNION ALL

            SELECT DATEADD(DAY, 1, full_date)
            FROM DateSeries
            WHERE full_date < @MaxDate
        )

        INSERT INTO dw.dim_date
        (
            date_key,
            full_date,
            calendar_year,
            calendar_quarter,
            month_number,
            month_name,
            year_month,
            day_of_month,
            day_name,
            day_of_week,
            is_weekend
        )
        SELECT
            YEAR(full_date) * 10000
                + MONTH(full_date) * 100
                + DAY(full_date),

            full_date,
            YEAR(full_date),
            DATEPART(QUARTER, full_date),
            MONTH(full_date),
            DATENAME(MONTH, full_date),
            CONVERT(CHAR(7), full_date, 120),
            DAY(full_date),
            DATENAME(WEEKDAY, full_date),

            -- Monday = 1, Sunday = 7
            (DATEDIFF(DAY, '19000101', full_date) % 7) + 1,

            CASE
                WHEN DATEDIFF(DAY, '19000101', full_date) % 7
                     IN (5, 6)
                THEN 1
                ELSE 0
            END

        FROM DateSeries ds
        WHERE NOT EXISTS
        (
            SELECT 1
            FROM dw.dim_date d
            WHERE d.full_date = ds.full_date
        )
        OPTION (MAXRECURSION 0);

    END;
END;
GO

------------------------------------------------------------
-- 5. EXECUTE ALL DIMENSION LOADING PROCEDURES
------------------------------------------------------------

EXEC dw.load_dim_customer;
EXEC dw.load_dim_product;
EXEC dw.load_dim_seller;
EXEC dw.load_dim_date;
GO

------------------------------------------------------------
-- 6. VALIDATE DIMENSION RECORD COUNTS
------------------------------------------------------------

SELECT 'dim_customer' AS table_name, COUNT(*) AS total_records
FROM dw.dim_customer

UNION ALL

SELECT 'dim_product', COUNT(*)
FROM dw.dim_product

UNION ALL

SELECT 'dim_seller', COUNT(*)
FROM dw.dim_seller

UNION ALL

SELECT 'dim_date', COUNT(*)
FROM dw.dim_date;
GO

------------------------------------------------------------
-- 7. SAMPLE DATA VALIDATION
------------------------------------------------------------

SELECT TOP 10 *
FROM dw.dim_customer;

SELECT TOP 10 *
FROM dw.dim_product;

SELECT TOP 10 *
FROM dw.dim_seller;

SELECT TOP 10 *
FROM dw.dim_date
ORDER BY full_date;
GO
