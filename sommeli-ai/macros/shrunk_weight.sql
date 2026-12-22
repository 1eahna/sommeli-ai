{# How far a group's average sits from the overall average, damped when n is small. #}
{% macro shrunk_weight(n, group_avg, overall_avg, k) -%}
    ({{ n }} / ({{ n }} + {{ k }})) * ({{ group_avg }} - {{ overall_avg }})
{%- endmacro %}
