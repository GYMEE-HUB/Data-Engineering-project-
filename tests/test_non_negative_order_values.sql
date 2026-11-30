SELECT *
FROM {{ ref('fact_order_items') }}
WHERE PRICE < 0
   OR FREIGHT_VALUE < 0
   OR COST < 0