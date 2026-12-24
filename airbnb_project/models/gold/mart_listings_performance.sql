
{{ config(materialized='table') }}

WITH listing_bookings AS (

    SELECT
        LISTING_KEY,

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

    GROUP BY LISTING_KEY
)

SELECT
    listings.LISTING_KEY,
    listings.LISTING_ID,
    listings.HOST_ID,
    listings.PROPERTY_TYPE,
    listings.ROOM_TYPE,
    listings.CITY,
    listings.COUNTRY,
    listings.ACCOMMODATES,
    listings.BEDROOMS,
    listings.BATHROOMS,
    listings.PRICE_PER_NIGHT,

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

FROM {{ ref('dim_listings') }} AS listings

LEFT JOIN listing_bookings AS bookings
    ON listings.LISTING_KEY = bookings.LISTING_KEY
