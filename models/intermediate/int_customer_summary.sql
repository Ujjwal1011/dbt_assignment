SELECT
    customer_id,
    customer_name,
    email,
    phone,
    customer_tier,
    city,
    country_code,
    COUNT(*) AS total_orders,
    SUM(gross_amount) AS total_gross_revenue,
    SUM(net_amount) AS total_net_revenue,
    {{ dbt_utils.safe_divide('SUM(net_amount)', 'COUNT(*)') }} AS avg_order_value,
    DATEDIFF('day', MAX(order_date), CURRENT_DATE) AS days_since_last_order,
    CASE
        WHEN COUNT(*) >= 10 THEN 'Platinum'
        WHEN COUNT(*) >= 5 THEN 'Gold'
        WHEN COUNT(*) >= 2 THEN 'Silver'
        ELSE 'Bronze'
    END AS customer_segment
FROM {{ ref('int_orders_enriched') }}
WHERE payment_status = 'success'
GROUP BY
    customer_id,
    customer_name,
    email,
    phone,
    customer_tier,
    city,
    country_code
