{% set categories = ['Electronics', 'Apparel', 'Home Goods'] %}

WITH order_data AS (
    SELECT
        stg_o.customer_id,
        stg_o.customer_name,
        stg_p.category,
        stg_o.net_amount
    FROM {{ ref('stg_orders') }} stg_o
    LEFT JOIN {{ ref('stg_products') }} stg_p
        ON stg_o.product_id = stg_p.product_id
)

SELECT
    customer_id,
    customer_name,
    {% for cat in categories %}
    SUM(CASE WHEN category = '{{ cat }}' THEN net_amount ELSE 0 END) AS {{ cat|lower|replace(' ','_') }}_revenue
    {% if not loop.last %},{% endif %}
    {% endfor %}
FROM order_data
GROUP BY customer_id, customer_name
ORDER BY customer_id
