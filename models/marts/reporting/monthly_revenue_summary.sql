WITH summary AS (
    SELECT
        DATE_PART('year', order_date) AS order_year,
        DATE_PART('month', order_date) AS order_month,
        COUNT(*) AS total_orders,
        SUM(gross_amount) AS total_gross_revenue,
        SUM(net_amount) AS total_net_revenue,
        AVG(net_amount) AS avg_order_value,
        AVG(discount_pct) AS avg_discount_pct,
        COUNT(DISTINCT customer_id) AS distinct_customers
    FROM {{ ref('fct_orders') }}
    WHERE payment_status = 'success'
    GROUP BY 1, 2
),
category_totals AS (
    SELECT
        DATE_PART('year', order_date) AS order_year,
        DATE_PART('month', order_date) AS order_month,
        category,
        SUM(net_amount) AS category_net_amount
    FROM {{ ref('fct_orders') }}
    WHERE payment_status = 'success'
    GROUP BY 1, 2, 3
),
top_category AS (
    SELECT DISTINCT
        order_year,
        order_month,
        FIRST_VALUE(category) OVER (
            PARTITION BY order_year, order_month
            ORDER BY category_net_amount DESC, category
        ) AS top_category
    FROM category_totals
)

SELECT
    s.order_year,
    s.order_month,
    s.total_orders,
    s.total_gross_revenue,
    s.total_net_revenue,
    s.avg_order_value,
    s.avg_discount_pct,
    s.distinct_customers,
    t.top_category
FROM summary s
LEFT JOIN top_category t
    USING (order_year, order_month)
ORDER BY order_year, order_month
