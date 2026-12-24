
{{ config(
    materialized='table'
) }}

WITH month_spine AS (

    -- Generate every month available in dim_date
    SELECT DISTINCT
        DATE_TRUNC('MONTH', FULL_DATE)::DATE AS MONTH_KEY
    FROM {{ ref('dim_date') }}

),

monthly_metrics AS (

    SELECT
        DATE_TRUNC('MONTH', d.FULL_DATE)::DATE AS MONTH_KEY,

        -- Booking volume
        COUNT(f.BOOKING_ID) AS TOTAL_BOOKINGS,

        SUM(
            IFF(f.BOOKING_STATUS = 'confirmed', 1, 0)
        ) AS CONFIRMED_BOOKINGS,

        SUM(
            IFF(f.BOOKING_STATUS = 'cancelled', 1, 0)
        ) AS CANCELLED_BOOKINGS,

        -- Booking amounts
        SUM(COALESCE(f.BOOKING_AMOUNT, 0))
            AS TOTAL_BOOKING_AMOUNT,

        SUM(
            IFF(
                f.BOOKING_STATUS = 'confirmed',
                COALESCE(f.BOOKING_AMOUNT, 0),
                0
            )
        ) AS CONFIRMED_BOOKING_AMOUNT,

        -- Booking charges
        SUM(COALESCE(f.TOTAL_BOOKING_CHARGES, 0))
            AS TOTAL_BOOKING_CHARGES,

        SUM(
            IFF(
                f.BOOKING_STATUS = 'confirmed',
                COALESCE(f.TOTAL_BOOKING_CHARGES, 0),
                0
            )
        ) AS CONFIRMED_BOOKING_CHARGES

    FROM {{ ref('fact_bookings') }} AS f

    INNER JOIN {{ ref('dim_date') }} AS d
        ON f.DATE_KEY = d.DATE_KEY

    GROUP BY 1

)

SELECT
    m.MONTH_KEY,
    YEAR(m.MONTH_KEY) AS YEAR_NUMBER,
    MONTH(m.MONTH_KEY) AS MONTH_NUMBER,
    TO_CHAR(m.MONTH_KEY, 'MMMM') AS MONTH_NAME,

    -- Booking volume
    COALESCE(mm.TOTAL_BOOKINGS, 0) AS TOTAL_BOOKINGS,
    COALESCE(mm.CONFIRMED_BOOKINGS, 0) AS CONFIRMED_BOOKINGS,
    COALESCE(mm.CANCELLED_BOOKINGS, 0) AS CANCELLED_BOOKINGS,

    COALESCE(
        ROUND(
            100.0 * mm.CANCELLED_BOOKINGS
            / NULLIF(mm.TOTAL_BOOKINGS, 0),
            2
        ),
        0
    ) AS CANCELLATION_RATE,

    -- Financial metrics
    COALESCE(mm.TOTAL_BOOKING_AMOUNT, 0)
        AS TOTAL_BOOKING_AMOUNT,

    COALESCE(mm.CONFIRMED_BOOKING_AMOUNT, 0)
        AS CONFIRMED_BOOKING_AMOUNT,

    COALESCE(mm.TOTAL_BOOKING_CHARGES, 0)
        AS TOTAL_BOOKING_CHARGES,

    COALESCE(mm.CONFIRMED_BOOKING_CHARGES, 0)
        AS CONFIRMED_BOOKING_CHARGES,

    COALESCE(
        ROUND(
            mm.TOTAL_BOOKING_AMOUNT
            / NULLIF(mm.TOTAL_BOOKINGS, 0),
            2
        ),
        0
    ) AS AVG_BOOKING_AMOUNT,

    COALESCE(
        ROUND(
            mm.CONFIRMED_BOOKING_AMOUNT
            / NULLIF(mm.CONFIRMED_BOOKINGS, 0),
            2
        ),
        0
    ) AS AVG_CONFIRMED_BOOKING_AMOUNT

FROM month_spine AS m

LEFT JOIN monthly_metrics AS mm
    ON m.MONTH_KEY = mm.MONTH_KEY
