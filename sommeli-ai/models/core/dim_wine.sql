-- One row per distinct wine. If a wine was logged twice, the latest entry describes it.
select
    wine_key,
    producer,
    wine_name,
    varietal,
    vintage_year,
    age_statement_years,
    country,
    region,
    sub_region,
    method
from {{ ref('int_tastings_corrected') }}
qualify row_number() over (partition by wine_key order by tasted_on desc nulls last, source_row desc) = 1
