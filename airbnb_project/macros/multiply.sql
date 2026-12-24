{% macro multiply(x, y, decimial=2) %}
    round({{ x}} * {{ y }}, {{ decimial }})
{% endmacro %}