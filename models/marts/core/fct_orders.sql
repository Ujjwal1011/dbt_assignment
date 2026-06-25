{{
config(
    materialized='incremental',
    unique_key='order_line_key',
    incremental_strategy='merge',
    on_schema_change='sync_all_columns',
    cluster_by=['order_date'],
    post_hook=[
        "alter table {{ this }} cluster by (order_date)",
        "{% if target.name == 'prod' %} grant select on {{ this }} to role prod_reader {% else %} select 1 {% endif %}"
    ]

)
}}

SELECT
    {{ dbt_utils.generate_surrogate_key(['order_id', 'product_id']) }} AS order_line_key,
    event_id,
    event_type,
    occurred_at,
    order_id,
    product_id,
    customer_id,
    customer_name,
    email,
    order_date,
    channel,
    currency_code,
    quantity,
    unit_price,
    order_total,
    discount_pct,
    payment_method,
    payment_status,
    gross_amount,
    net_amount,
    product_name,
    category,
    sub_category,
    brand,
    margin_pct,
    is_low_stock,
    is_discounted,
    {{ generate_row_key(['order_id','product_id']) }} AS order_line_key_custom,
    {% if var('show_margin', false) %}
    margin_pct - COALESCE(discount_pct, 0) AS effective_margin_pct,
    {% endif %}
    phone,
    customer_tier,
    city,
    country_code,
    channel_label,
    channel_group
FROM {{ ref('int_orders_enriched') }} join
{{ref('channel_mapping')}} on channel = channel_code
{% if is_incremental() %}
        where order_date > (
            select max(order_date)
            from {{ this }}
        ) and event_id is not null
{% else %}
WHERE event_id IS NOT NULL
{% endif %}
