
{{ config(
    materialized='table'
) }}

WITH bookings AS (

    SELECT
        BOOKING_ID,
        BOOKING_DATE,
        LISTING_ID,
        HOST_ID,
        NIGHTS_BOOKED,
        BOOKING_AMOUNT,
        CLEANING_FEE,
        SERVICE_FEE,
        TOTAL_BOOKING_CHARGES,
        BOOKING_STATUS

    FROM {{ ref('OBT') }}

)

SELECT
    bookings.BOOKING_ID,

    dim_date.DATE_KEY,
    dim_listings.LISTING_KEY,
    dim_hosts.HOST_KEY,

    bookings.NIGHTS_BOOKED,
    bookings.BOOKING_AMOUNT,
    bookings.CLEANING_FEE,
    bookings.SERVICE_FEE,
    bookings.TOTAL_BOOKING_CHARGES,
    bookings.BOOKING_STATUS

FROM bookings

LEFT JOIN {{ ref('dim_date') }} AS dim_date
    ON bookings.BOOKING_DATE = dim_date.FULL_DATE

LEFT JOIN {{ ref('dim_listings') }} AS dim_listings
    ON bookings.LISTING_ID = dim_listings.LISTING_ID

LEFT JOIN {{ ref('dim_hosts') }} AS dim_hosts
    ON bookings.HOST_ID = dim_hosts.HOST_ID
