{{ config(
    materialized='table'
) }}

WITH order_items AS (

    SELECT
        ORDER_ID,
        ORDER_ITEM_ID,
        PRODUCT_ID,
        SELLER_ID,
        PRICE,
        FREIGHT_VALUE,
        COST,
        GROSS_PROFIT,
        NET_PROFIT

    FROM {{ ref('stg_olist') }}

    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY ORDER_ID, ORDER_ITEM_ID
        ORDER BY PAYMENT_SEQUENTIAL
    ) = 1

)

SELECT
    ORDER_ID,
    ORDER_ITEM_ID,
    PRODUCT_ID,
    SELLER_ID,
    PRICE,
    FREIGHT_VALUE,
    PRICE + FREIGHT_VALUE AS ITEM_TOTAL,
    COST,
    GROSS_PROFIT,
    NET_PROFIT

FROM order_items