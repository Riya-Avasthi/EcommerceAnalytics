
/*
============================================================
MODULE 6: CREATE ANALYTICAL VIEWS
PROJECT: E-Commerce Business Intelligence & Customer Analytics
DATABASE: EcommerceAnalytics
SCHEMA: dw

Purpose:
Create business-friendly analytical views for Power BI.

Source:
- dw.dim_customer
- dw.dim_date
- dw.dim_product
- dw.dim_seller
- dw.fact_orders
- dw.fact_order_items
- dw.fact_payments
- dw.fact_reviews

Important:
- Physical dimension and fact tables remain unchanged.
- Payment and order-item facts are aggregated separately.
============================================================
*/

USE EcommerceAnalytics;
GO


/*============================================================
1. SALES PERFORMANCE VIEW

Grain: One row per purchase date.

Measures:
- Number of orders
- Number of order items
- Product revenue
- Freight value
- Total item value
- Average order value
============================================================*/

CREATE OR ALTER VIEW dw.vw_sales_performance
AS

WITH OrderMetrics AS
(
    SELECT
        order_purchase_date_key,
        COUNT(DISTINCT order_id) AS total_orders
    FROM dw.fact_orders
    WHERE order_purchase_date_key IS NOT NULL
    GROUP BY order_purchase_date_key
),

ItemMetrics AS
(
    SELECT
        order_purchase_date_key,
        COUNT_BIG(*) AS total_order_items,
        SUM(price) AS product_revenue,
        SUM(freight_value) AS freight_value,
        SUM(price + freight_value) AS total_item_value
    FROM dw.fact_order_items
    WHERE order_purchase_date_key IS NOT NULL
    GROUP BY order_purchase_date_key
)

SELECT
    d.date_key,
    d.full_date,
    d.calendar_year,
    d.calendar_quarter,
    d.month_number,
    d.month_name,
    d.year_month,

    ISNULL(o.total_orders, 0) AS total_orders,
    ISNULL(i.total_order_items, 0) AS total_order_items,

    ISNULL(i.product_revenue, 0) AS product_revenue,
    ISNULL(i.freight_value, 0) AS freight_value,
    ISNULL(i.total_item_value, 0) AS total_item_value,

    CAST(
        i.product_revenue / NULLIF(o.total_orders, 0)
        AS DECIMAL(18,2)
    ) AS average_product_revenue_per_order

FROM dw.dim_date d

LEFT JOIN OrderMetrics o
    ON d.date_key = o.order_purchase_date_key

LEFT JOIN ItemMetrics i
    ON d.date_key = i.order_purchase_date_key

WHERE
    o.total_orders IS NOT NULL
    OR i.total_order_items IS NOT NULL;
GO


/*============================================================
2. CUSTOMER ANALYTICS VIEW

Grain: One row per customer.

Measures:
- Total orders
- Total product revenue
- Average order value
- Last purchase date
- Recency
- Customer order frequency

Recency is calculated relative to the latest purchase date
in the dataset, not the current system date.
============================================================*/

CREATE OR ALTER VIEW dw.vw_customer_analytics
AS

WITH OrderItemTotals AS
(
    SELECT
        order_id,
        SUM(price) AS order_product_revenue,
        SUM(freight_value) AS order_freight_value
    FROM dw.fact_order_items
    GROUP BY order_id
),

CustomerMetrics AS
(
    SELECT
        o.customer_key,

        COUNT(DISTINCT o.order_id) AS total_orders,

        SUM(ISNULL(i.order_product_revenue, 0))
            AS total_product_revenue,

        SUM(ISNULL(i.order_freight_value, 0))
            AS total_freight_value,

        AVG(
            CAST(i.order_product_revenue AS DECIMAL(18,2))
        ) AS average_order_value,

        MIN(CAST(o.order_purchase_timestamp AS DATE))
            AS first_purchase_date,

        MAX(CAST(o.order_purchase_timestamp AS DATE))
            AS last_purchase_date

    FROM dw.fact_orders o

    LEFT JOIN OrderItemTotals i
        ON o.order_id = i.order_id

    GROUP BY o.customer_key
),

DatasetDates AS
(
    SELECT
        MAX(CAST(order_purchase_timestamp AS DATE))
            AS dataset_latest_purchase_date
    FROM dw.fact_orders
)

SELECT
    c.customer_key,
    c.customer_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,

    ISNULL(m.total_orders, 0) AS total_orders,

    ISNULL(m.total_product_revenue, 0)
        AS total_product_revenue,

    ISNULL(m.total_freight_value, 0)
        AS total_freight_value,

    m.average_order_value,
    m.first_purchase_date,
    m.last_purchase_date,

    DATEDIFF(
        DAY,
        m.last_purchase_date,
        dd.dataset_latest_purchase_date
    ) AS recency_days

FROM dw.dim_customer c

LEFT JOIN CustomerMetrics m
    ON c.customer_key = m.customer_key

CROSS JOIN DatasetDates dd;
GO


/*============================================================
3. PRODUCT PERFORMANCE VIEW

Grain: One row per product.

Measures:
- Total items sold
- Number of distinct orders
- Product revenue
- Freight value
- Total item value
- Average selling price
============================================================*/

CREATE OR ALTER VIEW dw.vw_product_performance
AS

SELECT
    p.product_key,
    p.product_id,

    p.product_category_name,
    p.product_category_english,

    p.product_name_length,
    p.product_description_length,
    p.product_photos_qty,

    COUNT_BIG(*) AS total_items_sold,

    COUNT(DISTINCT f.order_id) AS total_orders,

    SUM(f.price) AS product_revenue,

    SUM(f.freight_value) AS freight_value,

    SUM(f.price + f.freight_value) AS total_item_value,

    AVG(CAST(f.price AS DECIMAL(18,2)))
        AS average_selling_price

FROM dw.dim_product p

INNER JOIN dw.fact_order_items f
    ON p.product_key = f.product_key

GROUP BY
    p.product_key,
    p.product_id,
    p.product_category_name,
    p.product_category_english,
    p.product_name_length,
    p.product_description_length,
    p.product_photos_qty;
GO


/*============================================================
4. SELLER PERFORMANCE VIEW

Grain: One row per seller.

Measures:
- Total items sold
- Number of orders handled
- Product revenue
- Freight value
- Average selling price
============================================================*/

CREATE OR ALTER VIEW dw.vw_seller_performance
AS

SELECT
    s.seller_key,
    s.seller_id,
    s.seller_city,
    s.seller_state,

    COUNT_BIG(*) AS total_items_sold,

    COUNT(DISTINCT f.order_id) AS total_orders,

    SUM(f.price) AS product_revenue,

    SUM(f.freight_value) AS freight_value,

    SUM(f.price + f.freight_value) AS total_item_value,

    AVG(CAST(f.price AS DECIMAL(18,2)))
        AS average_selling_price

FROM dw.dim_seller s

INNER JOIN dw.fact_order_items f
    ON s.seller_key = f.seller_key

GROUP BY
    s.seller_key,
    s.seller_id,
    s.seller_city,
    s.seller_state;
GO


/*============================================================
5. DELIVERY PERFORMANCE VIEW

Grain: One row per order status.

Measures:
- Total orders
- Average delivery days
- Average estimated delivery days
- Average delivery delay

Positive delivery_delay_days means delivery took longer
than the estimated delivery duration.
============================================================*/

CREATE OR ALTER VIEW dw.vw_delivery_performance
AS

SELECT
    order_status,

    COUNT_BIG(*) AS total_orders,

    SUM(
        CASE
            WHEN order_delivered_customer_date IS NOT NULL
            THEN 1
            ELSE 0
        END
    ) AS delivered_orders,

    AVG(
        CAST(delivery_days AS DECIMAL(18,2))
    ) AS average_delivery_days,

    AVG(
        CAST(estimated_delivery_days AS DECIMAL(18,2))
    ) AS average_estimated_delivery_days,

    AVG(
        CASE
            WHEN delivery_days IS NOT NULL
                 AND estimated_delivery_days IS NOT NULL
            THEN CAST(
                delivery_days - estimated_delivery_days
                AS DECIMAL(18,2)
            )
        END
    ) AS average_delivery_delay_days

FROM dw.fact_orders

GROUP BY order_status;
GO


/*============================================================
6. REVIEW ANALYTICS VIEW

Grain: One row per review date.

Measures:
- Total reviews
- Average review score
- Review score distribution
============================================================*/

CREATE OR ALTER VIEW dw.vw_review_analytics
AS

SELECT
    d.date_key,
    d.full_date,
    d.calendar_year,
    d.month_number,
    d.month_name,
    d.year_month,

    COUNT_BIG(*) AS total_reviews,

    AVG(
        CAST(r.review_score AS DECIMAL(5,2))
    ) AS average_review_score,

    SUM(
        CASE WHEN r.review_score = 1 THEN 1 ELSE 0 END
    ) AS score_1_reviews,

    SUM(
        CASE WHEN r.review_score = 2 THEN 1 ELSE 0 END
    ) AS score_2_reviews,

    SUM(
        CASE WHEN r.review_score = 3 THEN 1 ELSE 0 END
    ) AS score_3_reviews,

    SUM(
        CASE WHEN r.review_score = 4 THEN 1 ELSE 0 END
    ) AS score_4_reviews,

    SUM(
        CASE WHEN r.review_score = 5 THEN 1 ELSE 0 END
    ) AS score_5_reviews

FROM dw.fact_reviews r

INNER JOIN dw.dim_date d
    ON r.review_date_key = d.date_key

GROUP BY
    d.date_key,
    d.full_date,
    d.calendar_year,
    d.month_number,
    d.month_name,
    d.year_month;
GO


/*============================================================
7. PAYMENT ANALYTICS VIEW

Grain: One row per payment type.

Measures:
- Number of payment records
- Number of distinct orders
- Total payment value
- Average payment value
- Average installments
============================================================*/

CREATE OR ALTER VIEW dw.vw_payment_analytics
AS

SELECT
    payment_type,

    COUNT_BIG(*) AS total_payment_records,

    COUNT(DISTINCT order_id) AS total_orders,

    SUM(payment_value) AS total_payment_value,

    AVG(
        CAST(payment_value AS DECIMAL(18,2))
    ) AS average_payment_value,

    AVG(
        CAST(payment_installments AS DECIMAL(10,2))
    ) AS average_installments

FROM dw.fact_payments

GROUP BY payment_type;
GO


/*============================================================
8. VIEW VALIDATION

Run these queries after creating the views.
============================================================*/

SELECT * FROM dw.vw_sales_performance;
GO

SELECT * FROM dw.vw_customer_analytics;
GO

SELECT * FROM dw.vw_product_performance;
GO

SELECT * FROM dw.vw_seller_performance;
GO

SELECT * FROM dw.vw_delivery_performance;
GO

SELECT * FROM dw.vw_review_analytics;
GO

SELECT * FROM dw.vw_payment_analytics;
GO


/*============================================================
9. BASIC VALIDATION SUMMARY
============================================================*/

SELECT
    'vw_sales_performance' AS view_name,
    COUNT_BIG(*) AS total_rows
FROM dw.vw_sales_performance

UNION ALL

SELECT
    'vw_customer_analytics',
    COUNT_BIG(*)
FROM dw.vw_customer_analytics

UNION ALL

SELECT
    'vw_product_performance',
    COUNT_BIG(*)
FROM dw.vw_product_performance

UNION ALL

SELECT
    'vw_seller_performance',
    COUNT_BIG(*)
FROM dw.vw_seller_performance

UNION ALL

SELECT
    'vw_delivery_performance',
    COUNT_BIG(*)
FROM dw.vw_delivery_performance

UNION ALL

SELECT
    'vw_review_analytics',
    COUNT_BIG(*)
FROM dw.vw_review_analytics

UNION ALL

SELECT
    'vw_payment_analytics',
    COUNT_BIG(*)
FROM dw.vw_payment_analytics;
GO






