
{{ config(materialized='table') }}

WITH host_listings AS (

    SELECT
        HOST_ID,
        COUNT(*) AS TOTAL_LISTINGS,
        AVG(PRICE_PER_NIGHT) AS AVG_LISTING_PRICE

    FROM {{ ref('dim_listings') }}

    GROUP BY HOST_ID
),

host_bookings AS (

    SELECT
        HOST_KEY,

        COUNT(*) AS TOTAL_BOOKINGS,

        COUNT_IF(BOOKING_STATUS = 'confirmed')
            AS CONFIRMED_BOOKINGS,

        COUNT_IF(BOOKING_STATUS = 'cancelled')
            AS CANCELLED_BOOKINGS,

        SUM(BOOKING_AMOUNT)
            AS TOTAL_BOOKING_AMOUNT,

        SUM(
            IFF(
                BOOKING_STATUS = 'confirmed',
                BOOKING_AMOUNT,
                0
            )
        ) AS CONFIRMED_BOOKING_AMOUNT,

        SUM(NIGHTS_BOOKED)
            AS TOTAL_BOOKED_NIGHTS,

        AVG(BOOKING_AMOUNT)
            AS AVG_BOOKING_AMOUNT,

        AVG(
            IFF(
                BOOKING_STATUS = 'confirmed',
                BOOKING_AMOUNT,
                NULL
            )
        ) AS AVG_CONFIRMED_BOOKING_AMOUNT

    FROM {{ ref('fact_bookings') }}

    GROUP BY HOST_KEY
)

SELECT
    hosts.HOST_KEY,
    hosts.HOST_ID,
    hosts.HOST_NAME,
    hosts.HOST_SINCE,
    hosts.IS_SUPERHOST,
    hosts.RESPONSE_RATE,

    COALESCE(listings.TOTAL_LISTINGS, 0)
        AS TOTAL_LISTINGS,

    listings.AVG_LISTING_PRICE,

    COALESCE(bookings.TOTAL_BOOKINGS, 0)
        AS TOTAL_BOOKINGS,

    COALESCE(bookings.CONFIRMED_BOOKINGS, 0)
        AS CONFIRMED_BOOKINGS,

    COALESCE(bookings.CANCELLED_BOOKINGS, 0)
        AS CANCELLED_BOOKINGS,

    ROUND(
        bookings.CANCELLED_BOOKINGS
        / NULLIF(bookings.TOTAL_BOOKINGS, 0) * 100,
        2
    ) AS CANCELLATION_RATE,

    COALESCE(bookings.TOTAL_BOOKING_AMOUNT, 0)
        AS TOTAL_BOOKING_AMOUNT,

    COALESCE(bookings.CONFIRMED_BOOKING_AMOUNT, 0)
        AS CONFIRMED_BOOKING_AMOUNT,

    COALESCE(bookings.TOTAL_BOOKED_NIGHTS, 0)
        AS TOTAL_BOOKED_NIGHTS,

    ROUND(bookings.AVG_BOOKING_AMOUNT, 2)
        AS AVG_BOOKING_AMOUNT,

    ROUND(bookings.AVG_CONFIRMED_BOOKING_AMOUNT, 2)
        AS AVG_CONFIRMED_BOOKING_AMOUNT

FROM {{ ref('dim_hosts') }} AS hosts

LEFT JOIN host_listings AS listings
    ON hosts.HOST_ID = listings.HOST_ID

LEFT JOIN host_bookings AS bookings
    ON hosts.HOST_KEY = bookings.HOST_KEY
