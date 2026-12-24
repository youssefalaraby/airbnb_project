WITH mart_totals AS (

    SELECT
        SUM(TOTAL_LISTINGS) AS TOTAL_LISTINGS,
        SUM(TOTAL_BOOKINGS) AS TOTAL_BOOKINGS,
        SUM(CONFIRMED_BOOKINGS) AS CONFIRMED_BOOKINGS,
        SUM(CANCELLED_BOOKINGS) AS CANCELLED_BOOKINGS
    FROM {{ ref('mart_host_performance') }}

)

SELECT *
FROM mart_totals
WHERE TOTAL_LISTINGS != (
        SELECT COUNT(*)
        FROM {{ ref('dim_listings') }}
    )
    OR TOTAL_BOOKINGS != (
        SELECT COUNT(*)
        FROM {{ ref('fact_bookings') }}
    )
    OR TOTAL_BOOKINGS != CONFIRMED_BOOKINGS + CANCELLED_BOOKINGS