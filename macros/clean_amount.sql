{% macro clean_amount(col) %}

TRIM(REPLACE(REPLACE({{col}}, '$', ''), ',', ''))::DECIMAL(12,2)

{% endmacro %}