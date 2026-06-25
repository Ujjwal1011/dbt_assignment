WITH channel_stats AS (
    SELECT
        order_date,
        channel,
        COUNT(*) AS total_orders,
        SUM(CASE WHEN payment_status = 'success' THEN 1 ELSE 0 END) AS successful_orders,
        SUM(net_amount) AS total_net_revenue,
        SUM(gross_amount) AS total_gross_revenue
    FROM {{ ref('fct_orders') }}
    GROUP BY order_date, channel
),
method_stats AS (
    SELECT
        order_date,
        channel,
        payment_method,
        COUNT(*) AS method_count
    FROM {{ ref('fct_orders') }}
    GROUP BY order_date, channel, payment_method
),
mode_payment AS (
    SELECT DISTINCT
        order_date,
        channel,
        FIRST_VALUE(payment_method) OVER (
            PARTITION BY order_date, channel
            ORDER BY method_count DESC, payment_method
        ) AS most_used_payment_method
    FROM method_stats
)

SELECT
    c.order_date,
    c.channel,
    c.total_orders,
    c.successful_orders,
    (c.successful_orders * 100.0) / NULLIF(c.total_orders, 0) AS success_rate_pct,
    c.total_gross_revenue,
    c.total_net_revenue,
    m.most_used_payment_method
FROM channel_stats c
LEFT JOIN mode_payment m
    ON c.order_date = m.order_date
    AND c.channel = m.channel
ORDER BY c.order_date, c.channel
