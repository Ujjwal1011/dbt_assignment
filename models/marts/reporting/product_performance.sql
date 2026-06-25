WITH product_stats AS (
    SELECT
        f.product_id,
        p.product_name,
        p.category,
        p.qty_on_hand,
        p.reorder_level,
        SUM(f.gross_amount) AS total_gross_revenue,
        SUM(f.net_amount) AS total_net_revenue,
        COUNT(*) AS total_orders,
        RANK() OVER (
            PARTITION BY p.category
            ORDER BY SUM(f.net_amount) DESC
        ) AS revenue_rank
    FROM {{ ref('fct_orders') }} f
    JOIN {{ ref('stg_products') }} p
        ON f.product_id = p.product_id
    GROUP BY
        f.product_id,
        p.product_name,
        p.category,
        p.qty_on_hand,
        p.reorder_level
)

SELECT
    ps.product_id,
    ps.product_name,
    ps.category,
    ps.total_gross_revenue,
    ps.total_net_revenue,
    ps.total_orders,
    ps.qty_on_hand,
    ps.reorder_level,
    ps.revenue_rank
FROM product_stats ps
ORDER BY ps.category, ps.revenue_rank
