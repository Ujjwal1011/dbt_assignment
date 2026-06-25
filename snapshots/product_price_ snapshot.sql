{% snapshot product_price_snapshot %}

{{
    config(
        target_schema='snapshots',
        unique_key='product_id',
        strategy='check',
        check_cols=['list_price', 'is_available']
    )
}}

WITH latest_product_state AS (

    SELECT
        TRIM(data:product_id::STRING) AS product_id,
        INITCAP(TRIM(data:product_name::STRING)) AS product_name,
        INITCAP(TRIM(data:category::STRING)) AS category,
        INITCAP(TRIM(data:sub_category::STRING)) AS sub_category,
        INITCAP(TRIM(data:brand::STRING)) AS brand,

        TRY_TO_BOOLEAN(data:is_available::STRING) AS is_available,

        TRY_TO_DECIMAL(
            REPLACE(REPLACE(data:pricing.list_price::STRING, '$', ''), ',', ''),
            12,
            2
        ) AS list_price,

        TRY_TO_DECIMAL(
            REPLACE(REPLACE(data:pricing.cost_price::STRING, '$', ''), ',', ''),
            12,
            2
        ) AS cost_price,

        _loaded_at::TIMESTAMP_NTZ AS _loaded_at

    FROM {{ source('raw_streamcart', 'raw_products') }}

    WHERE data:product_id IS NOT NULL

    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY TRIM(data:product_id::STRING)
        ORDER BY _loaded_at::TIMESTAMP_NTZ DESC
    ) = 1

)

SELECT *
FROM latest_product_state

{% endsnapshot %}