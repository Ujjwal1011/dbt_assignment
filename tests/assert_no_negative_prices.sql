select *
from {{ ref('stg_orders') }}
where unit_price < 0
  and unit_price is not null
