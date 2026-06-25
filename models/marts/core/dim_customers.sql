SELECT
    customer_id,
    customer_name,
    email,
    phone,
    customer_tier,
    city,
    sd_cc.country_code,
    total_orders,
    total_gross_revenue,
    total_net_revenue,
    {{ dbt_utils.safe_divide('total_net_revenue', 'total_orders') }} AS avg_order_value,
    days_since_last_order,
    customer_segment,
    country_name,
    region,
    currency_default
FROM {{ ref('int_customer_summary') }} int_md join
{{ref('country_config')}} sd_cc on sd_cc.country_code = int_md.country_code
