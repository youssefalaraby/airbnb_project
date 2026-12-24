
{{ config(
    materialized='table'
) }}

WITH hosts AS (

    SELECT
        HOST_ID,
        HOST_NAME,
        HOST_SINCE,
        IS_SUPERHOST,
        RESPONSE_RATE,
        CREATED_AT

    FROM {{ ref('slv_hosts') }}

)

SELECT
    ROW_NUMBER() OVER (
        ORDER BY HOST_ID
    ) AS HOST_KEY,

    HOST_ID,
    HOST_NAME,
    HOST_SINCE,
    IS_SUPERHOST,
    RESPONSE_RATE,
    CREATED_AT

FROM hosts
