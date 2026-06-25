{% snapshot customer_tier_snapshot %}

{{
    config(
        target_schema='snapshots',
        unique_key='customer_id',
        strategy='timestamp',
        updated_at='_loaded_at'
    )
}}

WITH latest_customer_state AS (
    SELECT
        TRIM(data:data.customer.id::STRING) AS customer_id,
        INITCAP(TRIM(data:data.customer.name::STRING)) AS customer_name,
        LOWER(TRIM(data:data.customer.email::STRING)) AS email,
        TRIM(data:data.customer.phone::STRING) AS phone,

        INITCAP(TRIM(data:data.customer.tier::STRING)) AS customer_tier,
        INITCAP(TRIM(data:data.customer.address.city::STRING)) AS city,
        UPPER(TRIM(data:data.customer.address.country::STRING)) AS country_code,

        _loaded_at::TIMESTAMP_NTZ AS _loaded_at

    FROM {{ source('raw_streamcart', 'raw_orders') }}

    WHERE data:data.customer.id IS NOT NULL

    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY TRIM(data:data.customer.id::STRING)
        ORDER BY _loaded_at::TIMESTAMP_NTZ DESC
    ) = 1

)
SELECT *
FROM latest_customer_state
{% endsnapshot %}