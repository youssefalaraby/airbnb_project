
{{ config(
    materialized='table'
) }}

WITH listings AS (

    SELECT
        LISTING_ID,
        HOST_ID,
        PROPERTY_TYPE,
        ROOM_TYPE,
        CITY,
        COUNTRY,
        ACCOMMODATES,
        BEDROOMS,
        BATHROOMS,
        PRICE_PER_NIGHT,
        CREATED_AT

    FROM {{ ref('slv_listings') }}

)

SELECT
    ROW_NUMBER() OVER (
        ORDER BY LISTING_ID
    ) AS LISTING_KEY,

    LISTING_ID,
    HOST_ID,
    PROPERTY_TYPE,
    ROOM_TYPE,
    CITY,
    COUNTRY,
    ACCOMMODATES,
    BEDROOMS,
    BATHROOMS,
    PRICE_PER_NIGHT,
    CREATED_AT

FROM listings
