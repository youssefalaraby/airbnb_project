
{% set configs = [
    {
        "model": "slv_bookings",
        "columns": "slv_bookings.*",
        "alias": "slv_bookings"
    },
    {
        "model": "slv_listings",
        "columns": "
            slv_listings.HOST_ID,
            slv_listings.PROPERTY_TYPE,
            slv_listings.ROOM_TYPE,
            slv_listings.CITY,
            slv_listings.COUNTRY,
            slv_listings.ACCOMMODATES,
            slv_listings.BEDROOMS,
            slv_listings.BATHROOMS,
            slv_listings.PRICE_PER_NIGHT,
            slv_listings.CREATED_AT AS LISTING_CREATED_AT
        ",
        "alias": "slv_listings",
        "join_condition": "slv_bookings.LISTING_ID = slv_listings.LISTING_ID"
    },
    {
        "model": "slv_hosts",
        "columns": "
            slv_hosts.HOST_NAME,
            slv_hosts.HOST_SINCE,
            slv_hosts.IS_SUPERHOST,
            slv_hosts.RESPONSE_RATE,
            slv_hosts.CREATED_AT AS HOST_CREATED_AT
        ",
        "alias": "slv_hosts",
        "join_condition": "slv_listings.HOST_ID = slv_hosts.HOST_ID"
    }
] %}

SELECT
    {% for config in configs %}
        {{ config["columns"] }}
        {% if not loop.last %},{% endif %}
    {% endfor %}

FROM
    {% for config in configs %}
        {% if loop.first %}
            {{ ref(config["model"]) }} AS {{ config["alias"] }}
        {% else %}
            LEFT JOIN {{ ref(config["model"]) }} AS {{ config["alias"] }}
                ON {{ config["join_condition"] }}
        {% endif %}
    {% endfor %}
