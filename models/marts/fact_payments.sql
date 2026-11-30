{{ config(
    materialized='table'
) }}

SELECT DISTINCT
    ORDER_ID,
    PAYMENT_SEQUENTIAL,
    PAYMENT_TYPE,
    PAYMENT_INSTALLMENTS,
    PAYMENT_VALUE

FROM {{ ref('stg_olist') }}