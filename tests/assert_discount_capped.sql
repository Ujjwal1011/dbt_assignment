select *
from {{ ref('stg_orders') }}
where discount_pct > 60
  and discount_pct is not null
