{{
config(
    materialized='incremental',
    unique_key=['event_id', 'product_id'],
    incremental_strategy='merge'
)


}}


WITH source As(
select * from {{ source('raw_streamcart', 'raw_orders') }}
{% if is_incremental() %}
    where _loaded_at > (select max(_loaded_at) from {{this}})
{% endif %}

),


extracted AS
(
    SELECT
        TRIM(data:data:event_id::STRING) AS event_id,

        LOWER(TRIM(data:data:event_type::STRING)) AS event_type,

        TO_TIMESTAMP_NTZ(
            data:data:occurred_at::STRING,
            'DD/MM/YYYY HH24:MI:SS'
        ) AS occurred_at,

        TRIM(data:data:customer:id::STRING) AS customer_id,

        INITCAP(TRIM(data:data:customer:name::STRING)) AS customer_name,

        LOWER(TRIM(data:data:customer:email::STRING)) AS email,

        RIGHT(
            REGEXP_REPLACE(data:data:customer:phone::STRING, '[^0-9]', ''),
            10
        ) AS phone,

        COALESCE(
            INITCAP(LOWER(TRIM(data:data:customer:tier::STRING))),
            'Standard'
        ) AS customer_tier,

        INITCAP(LOWER(TRIM(data:data:customer:address:city::STRING))) AS city,

        UPPER(TRIM(data:data:customer:address:country::STRING)) AS country_code,

        TRIM(data:data:order:order_id::STRING) AS order_id,

        LOWER(
            REPLACE(TRIM(data:data:order:channel::STRING), ' ', '_')
        ) AS channel,

        {{parse_date_flexible('data:data:order:placed_at::STRING', "'DD/MM/YYYY'", "'YYYY-MM-DD'")}} AS order_date,

        UPPER(TRIM(data:data:order:currency::STRING)) AS currency_code,

        {{clean_amount('data:data:order:total_amount::STRING')}} AS order_total,

        item.value:product_id::STRING AS product_id,

        NULLIF(
            TRY_TO_NUMBER(item.value:qty::STRING),
            0
        ) AS quantity,

        {{clean_amount('item.value:unit_price::STRING')}} AS unit_price,

        CASE
            WHEN TRY_TO_DOUBLE(item.value:discount_pct::STRING) > 60 THEN NULL
            ELSE TRY_TO_DOUBLE(item.value:discount_pct::STRING)
        END AS discount_pct,

        LOWER(
            REPLACE(TRIM(data:data:order:payment:method::STRING), ' ', '_')
        ) AS payment_method,

        LOWER(TRIM(data:data:order:payment:status::STRING)) AS payment_status,

        _loaded_at

    FROM source,
    LATERAL FLATTEN(INPUT => data:data:order:items) item

    {% if var('lookback_days', none) is not none %}
        where _loaded_at >= dateadd('day',-{{ var('lookback_days') }},current_timestamp)
    {% endif %}
),

calculated AS
(
    SELECT
        event_id,
        event_type,
        occurred_at,

        {% if target.name == 'prod' %}
        customer_id,
        customer_name,
        email,
        phone,
        {% else %}
        MD5(customer_id) as customer_id,
        'Customer_' || customer_id as customer_name,
        LOWER(MD5(email)) || '@masked.local' as email,
        REPEAT('*', 6) || RIGHT(phone, 4) as phone,
        {% endif %}

        customer_tier,
        city,
        country_code,
        order_id,
        channel,
        order_date,
        currency_code,
        order_total,
        product_id,
        quantity,
        unit_price,
        discount_pct,
        payment_method,
        payment_status,

        quantity * unit_price AS gross_amount,

        {{safe_net_amount('quantity * unit_price', 'discount_pct')}} AS net_amount,

        _loaded_at,
        'dbt_assignment' AS _source

    FROM extracted


),

deduplicated AS
(
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY event_id, product_id
            ORDER BY _loaded_at DESC
        ) AS rn
    FROM calculated
)

SELECT
    event_id,
    event_type,
    occurred_at,
    customer_id,
    customer_name,
    email,
    phone,
    customer_tier,
    city,
    country_code,
    order_id,
    channel,
    order_date,
    currency_code,
    order_total,
    product_id,
    quantity,
    unit_price,
    discount_pct,
    payment_method,
    payment_status,
    gross_amount,
    net_amount,
    _loaded_at
FROM deduplicated
WHERE rn = 1
