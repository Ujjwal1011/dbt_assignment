WITH source_data AS
(
    SELECT
        {{ dbt_utils.star(
            from=source('raw_streamcart', 'raw_products'),
            except=['_loaded_at', '_source']
        ) }},
        _loaded_at
    FROM {{ source('raw_streamcart', 'raw_products') }}
),

extracted AS
(
    SELECT
        TRIM(data:data:product_id::STRING) AS product_id,
        TRIM(data:data:name::STRING) AS product_name,
        INITCAP(LOWER(TRIM(data:data:category::STRING))) AS category,
        LOWER(TRIM(data:data:sub_category::STRING)) AS sub_category,
        INITCAP(LOWER(TRIM(data:data:brand::STRING))) AS brand,

        {{standardise_boolean('data:data:is_available::STRING')}} AS is_available,

        ARRAY_TO_STRING(data:data:tags::ARRAY, ',') AS tags,

        TRY_TO_DOUBLE(data:data:specs:weight_kg::STRING) AS weight_kg,
        TRY_TO_NUMBER(data:data:specs:warranty_yr::STRING) AS warranty_years,

        TRY_TO_DOUBLE(data:data:pricing:cost_price::STRING) AS cost_price,
        TRY_TO_DOUBLE(data:data:pricing:list_price::STRING) AS list_price,

        TRY_TO_NUMBER(data:data:stock:qty_on_hand::STRING) AS qty_on_hand,
        TRY_TO_NUMBER(data:data:stock:reorder_lvl::STRING) AS reorder_level,
        UPPER(TRIM(data:data:stock:warehouse::STRING)) AS warehouse_code,

        _loaded_at,

        ROW_NUMBER() OVER (
            PARTITION BY TRIM(data:data:product_id::STRING)
            ORDER BY _loaded_at DESC
        ) AS rn

    FROM source_data
),

final AS
(
    SELECT
        product_id,
        product_name,
        category,
        sub_category,
        brand,
        is_available,
        tags,
        weight_kg,
        warranty_years,
        cost_price,
        list_price,
        qty_on_hand,
        reorder_level,
        warehouse_code,

        ROUND(
            (list_price - cost_price) / NULLIF(list_price, 0) * 100,
            2
        ) AS margin_pct,

        CASE
            WHEN qty_on_hand <= reorder_level THEN TRUE
            ELSE FALSE
        END AS is_low_stock

    FROM extracted
    WHERE rn = 1
)

SELECT *
FROM final
