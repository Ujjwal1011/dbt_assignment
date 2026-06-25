{% macro standardise_boolean(col) %}

CASE
    WHEN LOWER(TRIM({{col}})) IN ('true', '1', 'yes', 'y') THEN TRUE
    ELSE FALSE
END

{% endmacro %}
