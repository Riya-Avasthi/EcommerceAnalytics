
USE EcommerceAnalytics;
GO

------------------------------------------------------------
-- 1. ORDERS FACT TABLE
-- Grain: One row per order
------------------------------------------------------------

IF OBJECT_ID('dw.fact_orders', 'U') IS NULL
BEGIN
    CREATE TABLE dw.fact_orders
    (
        order_key BIGINT IDENTITY(1,1) PRIMARY KEY,
        order_id NVARCHAR(50) NOT NULL UNIQUE,

        customer_key INT NULL,

        purchase_date_key INT NULL,
        approved_date_key INT NULL,
        carrier_date_key INT NULL,
        delivered_date_key INT NULL,
        estimated_delivery_date_key INT NULL,

        order_status NVARCHAR(50),

        order_purchase_timestamp DATETIME2,
        order_approved_at DATETIME2,
        order_delivered_carrier_date DATETIME2,
        order_delivered_customer_date DATETIME2,
        order_estimated_delivery_date DATETIME2,

        delivery_days INT,
        estimated_delivery_days INT,

        CONSTRAINT FK_fact_orders_customer
            FOREIGN KEY (customer_key)
            REFERENCES dw.dim_customer(customer_key),

        CONSTRAINT FK_fact_orders_purchase_date
            FOREIGN KEY (purchase_date_key)
            REFERENCES dw.dim_date(date_key),

        CONSTRAINT FK_fact_orders_approved_date
            FOREIGN KEY (approved_date_key)
            REFERENCES dw.dim_date(date_key),

        CONSTRAINT FK_fact_orders_carrier_date
            FOREIGN KEY (carrier_date_key)
            REFERENCES dw.dim_date(date_key),

        CONSTRAINT FK_fact_orders_delivered_date
            FOREIGN KEY (delivered_date_key)
            REFERENCES dw.dim_date(date_key),

        CONSTRAINT FK_fact_orders_estimated_date
            FOREIGN KEY (estimated_delivery_date_key)
            REFERENCES dw.dim_date(date_key)
    );
END;
GO

------------------------------------------------------------
-- 2. ORDER ITEMS FACT TABLE
-- Grain: One row per order item
------------------------------------------------------------

IF OBJECT_ID('dw.fact_order_items', 'U') IS NULL
BEGIN
    CREATE TABLE dw.fact_order_items
    (
        order_item_key BIGINT IDENTITY(1,1) PRIMARY KEY,

        order_id NVARCHAR(50) NOT NULL,
        order_item_id INT NOT NULL,

        customer_key INT NULL,
        product_key INT NULL,
        seller_key INT NULL,
        purchase_date_key INT NULL,

        shipping_limit_date DATETIME2,

        price DECIMAL(18,2),
        freight_value DECIMAL(18,2),

        CONSTRAINT UQ_fact_order_items
            UNIQUE (order_id, order_item_id),

        CONSTRAINT FK_fact_items_order
            FOREIGN KEY (order_id)
            REFERENCES dw.fact_orders(order_id),

        CONSTRAINT FK_fact_items_customer
            FOREIGN KEY (customer_key)
            REFERENCES dw.dim_customer(customer_key),

        CONSTRAINT FK_fact_items_product
            FOREIGN KEY (product_key)
            REFERENCES dw.dim_product(product_key),

        CONSTRAINT FK_fact_items_seller
            FOREIGN KEY (seller_key)
            REFERENCES dw.dim_seller(seller_key),

        CONSTRAINT FK_fact_items_purchase_date
            FOREIGN KEY (purchase_date_key)
            REFERENCES dw.dim_date(date_key)
    );
END;
GO

------------------------------------------------------------
-- 3. PAYMENTS FACT TABLE
-- Grain: One row per payment record
------------------------------------------------------------

IF OBJECT_ID('dw.fact_payments', 'U') IS NULL
BEGIN
    CREATE TABLE dw.fact_payments
    (
        payment_key BIGINT IDENTITY(1,1) PRIMARY KEY,

        order_id NVARCHAR(50) NOT NULL,
        payment_sequential INT,
        payment_type NVARCHAR(50),
        payment_installments INT,
        payment_value DECIMAL(18,2),

        CONSTRAINT FK_fact_payments_order
            FOREIGN KEY (order_id)
            REFERENCES dw.fact_orders(order_id)
    );
END;
GO

------------------------------------------------------------
-- 4. REVIEWS FACT TABLE
-- Grain: One row per source review record
------------------------------------------------------------

IF OBJECT_ID('dw.fact_reviews', 'U') IS NULL
BEGIN
    CREATE TABLE dw.fact_reviews
    (
        review_key BIGINT IDENTITY(1,1) PRIMARY KEY,

        review_id NVARCHAR(50),
        order_id NVARCHAR(50) NOT NULL,

        review_score INT,

        review_creation_date DATETIME2,
        review_answer_timestamp DATETIME2,

        review_date_key INT NULL,

        CONSTRAINT FK_fact_reviews_order
            FOREIGN KEY (order_id)
            REFERENCES dw.fact_orders(order_id),

        CONSTRAINT FK_fact_reviews_date
            FOREIGN KEY (review_date_key)
            REFERENCES dw.dim_date(date_key),

        CONSTRAINT CK_fact_reviews_score
            CHECK (review_score IS NULL OR review_score BETWEEN 1 AND 5)
    );
END;
GO

------------------------------------------------------------
-- 5. VALIDATION
------------------------------------------------------------

SELECT
    TABLE_SCHEMA,
    TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'dw'
ORDER BY TABLE_NAME;
GO
