WITH revenue AS (
    SELECT
        order_date,
        channel,
        SUM(net_amount) AS net_amount
    FROM {{ ref('fct_orders') }}
    GROUP BY order_date, channel
)

SELECT
    order_date,
    {{ dbt_utils.pivot(
        'channel',
        ['mobile_app', 'web', 'partner_api'],
        agg='sum',
        then_value='net_amount',
        else_value=0,
        quote_identifiers=False
    ) }}
FROM revenue
GROUP BY order_date
ORDER BY order_date
