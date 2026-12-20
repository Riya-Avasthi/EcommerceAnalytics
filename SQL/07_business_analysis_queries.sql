
/*
============================================================
PROJECT: E-COMMERCE BUSINESS INTELLIGENCE & CUSTOMER ANALYTICS
MODULE: 07 - BUSINESS ANALYSIS QUERIES
DATABASE: EcommerceAnalytics
SCHEMA: dw

PURPOSE:
Answer practical business questions using the analytical
views and existing fact/dimension tables.

IMPORTANT:
- No source tables are modified.
- No INSERT, UPDATE, DELETE or DROP operations.
- All queries are read-only.
============================================================
*/

USE EcommerceAnalytics;
GO


/*============================================================
01. OVERALL BUSINESS PERFORMANCE

Business Question:
What is the overall business performance?
============================================================*/

SELECT
    SUM(total_orders) AS total_orders,
    SUM(total_order_items) AS total_order_items,
    SUM(product_revenue) AS total_product_revenue,
    SUM(freight_value) AS total_freight_value,
    SUM(total_item_value) AS total_item_value,
    SUM(product_revenue) / NULLIF(SUM(total_orders), 0)
        AS average_product_revenue_per_order
FROM dw.vw_sales_performance;
GO


/*============================================================
02. MONTHLY SALES PERFORMANCE

Business Question:
How are sales and revenue changing over time?
============================================================*/

SELECT
    year_month,
    calendar_year,
    month_number,

    SUM(total_orders) AS total_orders,
    SUM(total_order_items) AS total_order_items,

    SUM(product_revenue) AS product_revenue,
    SUM(freight_value) AS freight_value,
    SUM(total_item_value) AS total_item_value,

    CAST(
        SUM(product_revenue)
        / NULLIF(SUM(total_orders), 0)
        AS DECIMAL(18,2)
    ) AS average_product_revenue_per_order

FROM dw.vw_sales_performance

GROUP BY
    year_month,
    calendar_year,
    month_number

ORDER BY
    calendar_year,
    month_number;
GO


/*============================================================
03. CUSTOMER REPEAT PURCHASE ANALYSIS

Business Question:
How many customers make repeat purchases?

Definitions:
One-time customer: 1 order
Repeat customer: More than 1 order
============================================================*/

WITH CustomerPurchaseGroups AS
(
    SELECT
        customer_key,
        total_orders,

        CASE
            WHEN total_orders = 1 THEN 'One-Time Customer'
            WHEN total_orders > 1 THEN 'Repeat Customer'
            ELSE 'No Purchase'
        END AS customer_type

    FROM dw.vw_customer_analytics
)

SELECT
    customer_type,

    COUNT(*) AS total_customers,

    SUM(total_orders) AS total_orders,

    CAST(
        COUNT(*) * 100.0
        / NULLIF(SUM(COUNT(*)) OVER (), 0)
        AS DECIMAL(10,2)
    ) AS customer_percentage

FROM CustomerPurchaseGroups

GROUP BY customer_type

ORDER BY total_customers DESC;
GO


/*============================================================
04. CUSTOMER REVENUE RANKING

Business Question:
Which customers generate the highest product revenue?
============================================================*/

SELECT TOP 20
    customer_id,
    customer_unique_id,
    customer_city,
    customer_state,

    total_orders,
    total_product_revenue,
    total_freight_value,
    average_order_value,

    first_purchase_date,
    last_purchase_date,
    recency_days

FROM dw.vw_customer_analytics

WHERE total_orders > 0

ORDER BY
    total_product_revenue DESC;
GO


/*============================================================
05. RFM CUSTOMER SEGMENTATION

Business Question:
Which customers are most valuable and engaged?

RFM:
R = Recency
F = Frequency
M = Monetary Value

Scoring:
5 = Best
1 = Lowest

Recency:
Lower recency days receive a higher score.

Frequency:
More orders receive a higher score.

Monetary:
Higher product revenue receives a higher score.

Note:
Segments are based on relative quintiles within this dataset.
============================================================*/

WITH RFMScores AS
(
    SELECT
        customer_key,
        customer_id,
        customer_unique_id,
        customer_city,
        customer_state,

        total_orders,
        total_product_revenue,
        recency_days,

        NTILE(5) OVER
        (
            ORDER BY recency_days DESC
        ) AS recency_score,

        NTILE(5) OVER
        (
            ORDER BY total_orders ASC
        ) AS frequency_score,

        NTILE(5) OVER
        (
            ORDER BY total_product_revenue ASC
        ) AS monetary_score

    FROM dw.vw_customer_analytics

    WHERE total_orders > 0
),

RFMSegments AS
(
    SELECT
        *,

        recency_score
        + frequency_score
        + monetary_score AS rfm_total_score,

        CONCAT(
            recency_score,
            frequency_score,
            monetary_score
        ) AS rfm_score

    FROM RFMScores
)

SELECT
    customer_key,
    customer_id,
    customer_unique_id,

    total_orders,
    total_product_revenue,
    recency_days,

    recency_score,
    frequency_score,
    monetary_score,

    rfm_score,
    rfm_total_score,

    CASE
        WHEN recency_score >= 4
             AND frequency_score >= 4
             AND monetary_score >= 4
            THEN 'Champions'

        WHEN recency_score >= 3
             AND frequency_score >= 4
            THEN 'Loyal Customers'

        WHEN recency_score >= 4
             AND frequency_score <= 2
            THEN 'Recent Customers'

        WHEN recency_score <= 2
             AND frequency_score >= 3
             AND monetary_score >= 3
            THEN 'At Risk - Valuable Customers'

        WHEN recency_score <= 2
             AND frequency_score <= 2
            THEN 'Inactive Customers'

        ELSE 'Regular Customers'
    END AS customer_segment

FROM RFMSegments

ORDER BY
    rfm_total_score DESC,
    total_product_revenue DESC;
GO


/*============================================================
06. CUSTOMER SEGMENT SUMMARY

Business Question:
How many customers belong to each RFM segment?
============================================================*/

WITH RFMScores AS
(
    SELECT
        customer_key,
        total_orders,
        total_product_revenue,
        recency_days,

        NTILE(5) OVER
        (
            ORDER BY recency_days DESC
        ) AS r_score,

        NTILE(5) OVER
        (
            ORDER BY total_orders ASC
        ) AS f_score,

        NTILE(5) OVER
        (
            ORDER BY total_product_revenue ASC
        ) AS m_score

    FROM dw.vw_customer_analytics

    WHERE total_orders > 0
),

CustomerSegments AS
(
    SELECT
        *,

        CASE
            WHEN r_score >= 4
                 AND f_score >= 4
                 AND m_score >= 4
                THEN 'Champions'

            WHEN r_score >= 3
                 AND f_score >= 4
                THEN 'Loyal Customers'

            WHEN r_score >= 4
                 AND f_score <= 2
                THEN 'Recent Customers'

            WHEN r_score <= 2
                 AND f_score >= 3
                 AND m_score >= 3
                THEN 'At Risk - Valuable Customers'

            WHEN r_score <= 2
                 AND f_score <= 2
                THEN 'Inactive Customers'

            ELSE 'Regular Customers'
        END AS customer_segment

    FROM RFMScores
)

SELECT
    customer_segment,

    COUNT(*) AS total_customers,

    SUM(total_orders) AS total_orders,

    SUM(total_product_revenue) AS total_product_revenue,

    AVG(total_product_revenue) AS average_customer_revenue

FROM CustomerSegments

GROUP BY customer_segment

ORDER BY total_product_revenue DESC;
GO


/*============================================================
07. PRODUCT CATEGORY PERFORMANCE

Business Question:
Which product categories generate the most revenue?
============================================================*/

SELECT
    COALESCE(
        product_category_english,
        product_category_name,
        'Uncategorized'
    ) AS product_category,

    SUM(total_items_sold) AS total_items_sold,

    SUM(total_orders) AS total_orders,

    SUM(product_revenue) AS product_revenue,

    SUM(freight_value) AS freight_value,

    SUM(total_item_value) AS total_item_value,

    AVG(average_selling_price) AS average_selling_price

FROM dw.vw_product_performance

GROUP BY
    COALESCE(
        product_category_english,
        product_category_name,
        'Uncategorized'
    )

ORDER BY product_revenue DESC;
GO


/*============================================================
08. TOP 20 BEST-SELLING PRODUCTS

Business Question:
Which individual products perform best?
============================================================*/

SELECT TOP 20
    product_id,

    product_category_english,
    product_category_name,

    total_items_sold,
    total_orders,

    product_revenue,
    freight_value,
    total_item_value,

    average_selling_price

FROM dw.vw_product_performance

ORDER BY
    total_items_sold DESC,
    product_revenue DESC;
GO


/*============================================================
09. SELLER PERFORMANCE RANKING

Business Question:
Which sellers generate the highest product revenue?
============================================================*/

SELECT TOP 20
    seller_id,
    seller_city,
    seller_state,

    total_items_sold,
    total_orders,

    product_revenue,
    freight_value,
    total_item_value,

    average_selling_price,

    RANK() OVER
    (
        ORDER BY product_revenue DESC
    ) AS revenue_rank

FROM dw.vw_seller_performance

ORDER BY
    product_revenue DESC;
GO


/*============================================================
10. DELIVERY PERFORMANCE BY ORDER STATUS

Business Question:
How does delivery performance differ by order status?
============================================================*/

SELECT
    order_status,

    total_orders,
    delivered_orders,

    average_delivery_days,
    average_estimated_delivery_days,

    average_delivery_delay_days

FROM dw.vw_delivery_performance

ORDER BY total_orders DESC;
GO


/*============================================================
11. LATE DELIVERY ANALYSIS

Business Question:
How many delivered orders arrived after the estimated
delivery date?

Definition:
Late delivery =
Actual delivery date > Estimated delivery date.

This compares actual calendar dates rather than delivery
duration against estimated duration.
============================================================*/

SELECT
    COUNT_BIG(*) AS total_delivered_orders,

    SUM(
        CASE
            WHEN order_delivered_customer_date
                 > order_estimated_delivery_date
                THEN 1
            ELSE 0
        END
    ) AS late_delivered_orders,

    SUM(
        CASE
            WHEN order_delivered_customer_date
                 <= order_estimated_delivery_date
                THEN 1
            ELSE 0
        END
    ) AS on_time_or_early_orders,

    CAST(
        SUM(
            CASE
                WHEN order_delivered_customer_date
                     > order_estimated_delivery_date
                    THEN 1.0
                ELSE 0.0
            END
        ) * 100.0
        / NULLIF(COUNT_BIG(*), 0)
        AS DECIMAL(10,2)
    ) AS late_delivery_percentage,

    AVG(
        CASE
            WHEN order_delivered_customer_date
                 > order_estimated_delivery_date
            THEN CAST(
                DATEDIFF(
                    DAY,
                    order_estimated_delivery_date,
                    order_delivered_customer_date
                ) AS DECIMAL(10,2)
            )
        END
    ) AS average_days_late

FROM dw.fact_orders

WHERE
    order_status = 'delivered'
    AND order_delivered_customer_date IS NOT NULL
    AND order_estimated_delivery_date IS NOT NULL;
GO


/*============================================================
12. REVIEW SCORE ANALYSIS

Business Question:
How satisfied are customers with their purchases?
============================================================*/

SELECT
    SUM(total_reviews) AS total_reviews,

    SUM(score_1_reviews) AS score_1_reviews,
    SUM(score_2_reviews) AS score_2_reviews,
    SUM(score_3_reviews) AS score_3_reviews,
    SUM(score_4_reviews) AS score_4_reviews,
    SUM(score_5_reviews) AS score_5_reviews,

    CAST(
        SUM(
            average_review_score * total_reviews
        )
        / NULLIF(SUM(total_reviews), 0)
        AS DECIMAL(5,2)
    ) AS overall_average_review_score

FROM dw.vw_review_analytics;
GO


/*============================================================
13. REVIEW SCORE DISTRIBUTION

Business Question:
How does customer satisfaction change over time?
============================================================*/

SELECT
    year_month,

    SUM(total_reviews) AS total_reviews,

    CAST(
        SUM(average_review_score * total_reviews)
        / NULLIF(SUM(total_reviews), 0)
        AS DECIMAL(5,2)
    ) AS average_review_score,

    SUM(score_1_reviews) AS score_1_reviews,
    SUM(score_2_reviews) AS score_2_reviews,
    SUM(score_3_reviews) AS score_3_reviews,
    SUM(score_4_reviews) AS score_4_reviews,
    SUM(score_5_reviews) AS score_5_reviews

FROM dw.vw_review_analytics

GROUP BY year_month

ORDER BY year_month;
GO


/*============================================================
14. PAYMENT METHOD ANALYSIS

Business Question:
Which payment methods are most frequently used?
============================================================*/

SELECT
    payment_type,

    total_payment_records,
    total_orders,

    total_payment_value,
    average_payment_value,
    average_installments,

    CAST(
        total_payment_value * 100.0
        / NULLIF(
            SUM(total_payment_value) OVER (),
            0
        )
        AS DECIMAL(10,2)
    ) AS payment_value_percentage

FROM dw.vw_payment_analytics

ORDER BY total_payment_value DESC;
GO


/*============================================================
15. ORDER STATUS ANALYSIS

Business Question:
What is the distribution of orders by status?
============================================================*/

SELECT
    order_status,

    total_orders,

    CAST(
        total_orders * 100.0
        / NULLIF(SUM(total_orders) OVER (), 0)
        AS DECIMAL(10,2)
    ) AS order_status_percentage

FROM dw.vw_delivery_performance

ORDER BY total_orders DESC;
GO


/*============================================================
16. PAYMENT VS ORDER ITEM VALUE RECONCILIATION

Business Question:
How does the payment amount compare with the order item
amount (product price + freight)?

IMPORTANT:
Aggregate both fact tables to order level BEFORE joining.
This avoids one-to-many row multiplication.
============================================================*/

WITH OrderItemAmounts AS
(
    SELECT
        order_id,

        SUM(price) AS product_revenue,

        SUM(freight_value) AS freight_value,

        SUM(price + freight_value) AS order_item_value

    FROM dw.fact_order_items

    GROUP BY order_id
),

OrderPaymentAmounts AS
(
    SELECT
        order_id,

        SUM(payment_value) AS order_payment_value

    FROM dw.fact_payments

    GROUP BY order_id
),

OrderReconciliation AS
(
    SELECT
        COALESCE(i.order_id, p.order_id) AS order_id,

        ISNULL(i.product_revenue, 0) AS product_revenue,

        ISNULL(i.freight_value, 0) AS freight_value,

        ISNULL(i.order_item_value, 0) AS order_item_value,

        ISNULL(p.order_payment_value, 0) AS payment_value,

        ISNULL(p.order_payment_value, 0)
        - ISNULL(i.order_item_value, 0) AS payment_difference

    FROM OrderItemAmounts i

    FULL OUTER JOIN OrderPaymentAmounts p
        ON i.order_id = p.order_id
)

SELECT
    COUNT(*) AS total_orders,

    SUM(order_item_value) AS total_order_item_value,

    SUM(payment_value) AS total_payment_value,

    SUM(payment_difference) AS total_payment_difference,

    SUM(
        CASE
            WHEN ABS(payment_difference) < 0.01
                THEN 1
            ELSE 0
        END
    ) AS matching_orders,

    SUM(
        CASE
            WHEN ABS(payment_difference) >= 0.01
                THEN 1
            ELSE 0
        END
    ) AS orders_with_difference

FROM OrderReconciliation;
GO


/*============================================================
17. LARGEST PAYMENT DIFFERENCES BY ORDER

Business Question:
Which orders have the largest differences between
payment amount and order item value?
============================================================*/

WITH OrderItemAmounts AS
(
    SELECT
        order_id,

        SUM(price + freight_value) AS order_item_value

    FROM dw.fact_order_items

    GROUP BY order_id
),

OrderPaymentAmounts AS
(
    SELECT
        order_id,

        SUM(payment_value) AS payment_value

    FROM dw.fact_payments

    GROUP BY order_id
)

SELECT TOP 20
    i.order_id,

    i.order_item_value,

    p.payment_value,

    p.payment_value - i.order_item_value
        AS payment_difference

FROM OrderItemAmounts i

INNER JOIN OrderPaymentAmounts p
    ON i.order_id = p.order_id

ORDER BY
    ABS(p.payment_value - i.order_item_value) DESC;
GO


/*============================================================
END OF MODULE 07
============================================================*/
