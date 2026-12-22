-- Applies the hand-written fixes in seeds/tasting_corrections.csv.
-- The original log is left alone, so every fix is visible and reviewable.
with corrections as (

    select
        lower(producer) as producer_key,
        lower(wine_name) as wine_name_key,
        max(case when field = 'varietal' then corrected_value end) as varietal,
        coalesce(bool_or(field = 'exclude' and lower(corrected_value) = 'true'), false) as is_excluded
    from {{ ref('tasting_corrections') }}
    {% if var('legacy_scoring') %} where false {% endif %}
    group by 1, 2

)

select
    t.* replace (coalesce(c.varietal, t.varietal) as varietal),
    coalesce(t.cost_paid, t.est_retail) as cost,
    md5(concat_ws('|',
        lower(coalesce(t.producer, '')),
        lower(coalesce(t.wine_name, '')),
        lower(coalesce(c.varietal, t.varietal, '')),
        coalesce(t.vintage_year::varchar, ''),
        coalesce(t.age_statement_years::varchar, '')
    )) as wine_key
from {{ ref('stg_tastings') }} as t
left join corrections as c
    on lower(t.producer) = c.producer_key
    and lower(t.wine_name) = c.wine_name_key
where not coalesce(c.is_excluded, false)
