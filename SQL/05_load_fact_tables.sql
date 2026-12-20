
USE EcommerceAnalytics;
GO

/*
============================================================
 MODULE 05: FACT TABLE LOADING
============================================================

 SOURCE:
    stg.orders
    stg.order_items
    stg.payments
    stg.reviews

 TARGET:
    dw.fact_orders
    dw.fact_order_items
    dw.fact_payments
    dw.fact_reviews

 LOADING STRATEGY:
    FULL REFRESH

 PROCESS:
    1. Alter nullable foreign keys
    2. Create loading procedures
    3. Delete previous fact records
    4. Reload all fact records
    5. Validate results

 NOTE:
    DELETE is used instead of TRUNCATE because
    foreign-key constraints exist between fact tables.
============================================================
*/


------------------------------------------------------------
-- 1. ALTER FOREIGN KEY COLUMNS
-- Allow NULL when a dimension lookup is unavailable.
------------------------------------------------------------

-- FACT ORDERS

ALTER TABLE dw.fact_orders
ALTER COLUMN customer_key INT NULL;
GO

ALTER TABLE dw.fact_orders
ALTER COLUMN order_purchase_date_key INT NULL;
GO

ALTER TABLE dw.fact_orders
ALTER COLUMN order_approved_date_key INT NULL;
GO

ALTER TABLE dw.fact_orders
ALTER COLUMN order_delivered_carrier_date_key INT NULL;
GO

ALTER TABLE dw.fact_orders
ALTER COLUMN order_delivered_customer_date_key INT NULL;
GO

ALTER TABLE dw.fact_orders
ALTER COLUMN order_estimated_delivery_date_key INT NULL;
GO


-- FACT ORDER ITEMS

ALTER TABLE dw.fact_order_items
ALTER COLUMN customer_key INT NULL;
GO

ALTER TABLE dw.fact_order_items
ALTER COLUMN product_key INT NULL;
GO

ALTER TABLE dw.fact_order_items
ALTER COLUMN seller_key INT NULL;
GO

ALTER TABLE dw.fact_order_items
ALTER COLUMN order_purchase_date_key INT NULL;
GO


-- FACT REVIEWS

ALTER TABLE dw.fact_reviews
ALTER COLUMN review_date_key INT NULL;
GO


------------------------------------------------------------
-- 2. LOAD FACT ORDERS
-- Grain: One row per order
------------------------------------------------------------

CREATE OR ALTER PROCEDURE dw.load_fact_orders
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dw.fact_orders
    (
        order_id,
        customer_key,

        order_purchase_date_key,
        order_approved_date_key,
        order_delivered_carrier_date_key,
        order_delivered_customer_date_key,
        order_estimated_delivery_date_key,

        order_status,

        order_purchase_timestamp,
        order_approved_at,
        order_delivered_carrier_date,
        order_delivered_customer_date,
        order_estimated_delivery_date,

        delivery_days,
        estimated_delivery_days
    )

    SELECT
        o.order_id,
        c.customer_key,

        dp.date_key,
        da.date_key,
        dc.date_key,
        dd.date_key,
        de.date_key,

        o.order_status,

        o.order_purchase_timestamp,
        o.order_approved_at,
        o.order_delivered_carrier_date,
        o.order_delivered_customer_date,
        o.order_estimated_delivery_date,

        CASE
            WHEN o.order_delivered_customer_date IS NOT NULL
            THEN DATEDIFF(
                DAY,
                o.order_purchase_timestamp,
                o.order_delivered_customer_date
            )
        END,

        CASE
            WHEN o.order_estimated_delivery_date IS NOT NULL
            THEN DATEDIFF(
                DAY,
                o.order_purchase_timestamp,
                o.order_estimated_delivery_date
            )
        END

    FROM stg.orders o

    LEFT JOIN dw.dim_customer c
        ON o.customer_id = c.customer_id

    LEFT JOIN dw.dim_date dp
        ON CAST(o.order_purchase_timestamp AS DATE) = dp.full_date

    LEFT JOIN dw.dim_date da
        ON CAST(o.order_approved_at AS DATE) = da.full_date

    LEFT JOIN dw.dim_date dc
        ON CAST(o.order_delivered_carrier_date AS DATE) = dc.full_date

    LEFT JOIN dw.dim_date dd
        ON CAST(o.order_delivered_customer_date AS DATE) = dd.full_date

    LEFT JOIN dw.dim_date de
        ON CAST(o.order_estimated_delivery_date AS DATE) = de.full_date;

END;
GO


------------------------------------------------------------
-- 3. LOAD FACT ORDER ITEMS
-- Grain: One row per order item
------------------------------------------------------------

CREATE OR ALTER PROCEDURE dw.load_fact_order_items
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dw.fact_order_items
    (
        order_id,
        order_item_id,

        customer_key,
        product_key,
        seller_key,
        order_purchase_date_key,

        shipping_limit_date,

        price,
        freight_value
    )

    SELECT
        oi.order_id,
        oi.order_item_id,

        c.customer_key,
        p.product_key,
        s.seller_key,
        d.date_key,

        oi.shipping_limit_date,

        oi.price,
        oi.freight_value

    FROM stg.order_items oi

    INNER JOIN dw.fact_orders fo
        ON oi.order_id = fo.order_id

    LEFT JOIN stg.orders o
        ON oi.order_id = o.order_id

    LEFT JOIN dw.dim_customer c
        ON o.customer_id = c.customer_id

    LEFT JOIN dw.dim_product p
        ON oi.product_id = p.product_id

    LEFT JOIN dw.dim_seller s
        ON oi.seller_id = s.seller_id

    LEFT JOIN dw.dim_date d
        ON CAST(o.order_purchase_timestamp AS DATE) = d.full_date;

END;
GO


------------------------------------------------------------
-- 4. LOAD FACT PAYMENTS
-- Grain: One row per payment record
------------------------------------------------------------

CREATE OR ALTER PROCEDURE dw.load_fact_payments
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dw.fact_payments
    (
        order_id,
        payment_sequential,
        payment_type,
        payment_installments,
        payment_value
    )

    SELECT
        p.order_id,
        p.payment_sequential,
        p.payment_type,
        p.payment_installments,
        p.payment_value

    FROM stg.payments p

    INNER JOIN dw.fact_orders fo
        ON p.order_id = fo.order_id;

END;
GO


------------------------------------------------------------
-- 5. LOAD FACT REVIEWS
-- Grain: One row per source review record
------------------------------------------------------------

CREATE OR ALTER PROCEDURE dw.load_fact_reviews
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dw.fact_reviews
    (
        review_id,
        order_id,
        review_score,
        review_creation_date,
        review_answer_timestamp,
        review_date_key
    )

    SELECT
        r.review_id,
        r.order_id,
        r.review_score,
        r.review_creation_date,
        r.review_answer_timestamp,
        d.date_key

    FROM stg.reviews r

    INNER JOIN dw.fact_orders fo
        ON r.order_id = fo.order_id

    LEFT JOIN dw.dim_date d
        ON CAST(r.review_creation_date AS DATE) = d.full_date;

END;
GO


------------------------------------------------------------
-- 6. MASTER LOADING PROCEDURE
-- Full refresh of all four fact tables
------------------------------------------------------------

CREATE OR ALTER PROCEDURE dw.load_all_facts
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY

        BEGIN TRANSACTION;

        PRINT 'Starting fact table full refresh...';

        ----------------------------------------------------
        -- DELETE EXISTING RECORDS
        -- Child tables first, parent table last
        ----------------------------------------------------

        PRINT 'Deleting previous fact records...';

        DELETE FROM dw.fact_reviews;

        DELETE FROM dw.fact_payments;

        DELETE FROM dw.fact_order_items;

        DELETE FROM dw.fact_orders;


        ----------------------------------------------------
        -- LOAD FACT TABLES
        -- Parent first, dependent tables afterwards
        ----------------------------------------------------

        PRINT 'Loading fact_orders...';

        EXEC dw.load_fact_orders;


        PRINT 'Loading fact_order_items...';

        EXEC dw.load_fact_order_items;


        PRINT 'Loading fact_payments...';

        EXEC dw.load_fact_payments;


        PRINT 'Loading fact_reviews...';

        EXEC dw.load_fact_reviews;


        COMMIT TRANSACTION;

        PRINT 'All fact tables loaded successfully.';

    END TRY

    BEGIN CATCH

        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        PRINT 'Fact loading failed. Transaction rolled back.';

        THROW;

    END CATCH

END;
GO


------------------------------------------------------------
-- 7. EXECUTE MASTER PROCEDURE
------------------------------------------------------------

EXEC dw.load_all_facts;
GO


------------------------------------------------------------
-- 8. FACT TABLE ROW COUNT VALIDATION
------------------------------------------------------------

SELECT
    'fact_orders' AS table_name,
    COUNT(*) AS total_records
FROM dw.fact_orders

UNION ALL

SELECT
    'fact_order_items',
    COUNT(*)
FROM dw.fact_order_items

UNION ALL

SELECT
    'fact_payments',
    COUNT(*)
FROM dw.fact_payments

UNION ALL

SELECT
    'fact_reviews',
    COUNT(*)
FROM dw.fact_reviews;
GO


------------------------------------------------------------
-- 9. FOREIGN KEY NULL VALIDATION
------------------------------------------------------------

SELECT
    'fact_orders - customer_key' AS validation_check,
    COUNT(*) AS missing_records
FROM dw.fact_orders
WHERE customer_key IS NULL

UNION ALL

SELECT
    'fact_orders - purchase_date_key',
    COUNT(*)
FROM dw.fact_orders
WHERE order_purchase_date_key IS NULL

UNION ALL

SELECT
    'fact_order_items - customer_key',
    COUNT(*)
FROM dw.fact_order_items
WHERE customer_key IS NULL

UNION ALL

SELECT
    'fact_order_items - product_key',
    COUNT(*)
FROM dw.fact_order_items
WHERE product_key IS NULL

UNION ALL

SELECT
    'fact_order_items - seller_key',
    COUNT(*)
FROM dw.fact_order_items
WHERE seller_key IS NULL

UNION ALL

SELECT
    'fact_order_items - purchase_date_key',
    COUNT(*)
FROM dw.fact_order_items
WHERE order_purchase_date_key IS NULL

UNION ALL

SELECT
    'fact_reviews - review_date_key',
    COUNT(*)
FROM dw.fact_reviews
WHERE review_date_key IS NULL;
GO


------------------------------------------------------------
-- 10. REVENUE VALIDATION
------------------------------------------------------------

SELECT
    COUNT(*) AS total_order_items,

    SUM(price) AS total_product_revenue,

    SUM(freight_value) AS total_freight_value,

    SUM(price + freight_value) AS total_item_value

FROM dw.fact_order_items;
GO


------------------------------------------------------------
-- 11. PAYMENT VALIDATION
------------------------------------------------------------

SELECT
    COUNT(*) AS total_payment_records,

    SUM(payment_value) AS total_payment_value

FROM dw.fact_payments;
GO


------------------------------------------------------------
-- 12. ORDER STATUS VALIDATION
------------------------------------------------------------

SELECT
    order_status,
    COUNT(*) AS total_orders

FROM dw.fact_orders

GROUP BY order_status

ORDER BY total_orders DESC;
GO


------------------------------------------------------------
-- 13. SAMPLE DATA VALIDATION
------------------------------------------------------------

SELECT TOP 10 *
FROM dw.fact_orders;

SELECT TOP 10 *
FROM dw.fact_order_items;

SELECT TOP 10 *
FROM dw.fact_payments;

SELECT TOP 10 *
FROM dw.fact_reviews;
GO

SELECT @@SPID AS CurrentSessionID;
ROLLBACK TRANSACTION;

