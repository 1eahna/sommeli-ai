-- One row per logged tasting, typed and tidied. No rows are dropped here.
with source as (

    select * from {{ source('raw', 'tastings') }}

)

select
    tasting_id,
    producer,
    varietal,
    wine_name,

    -- "10" on a port is its age, not a vintage; "2019-2020" keeps the first year
    case when regexp_matches(vintage, '^\d{4}') then left(vintage, 4)::integer end as vintage_year,
    case when regexp_matches(vintage, '^\d{1,2}$') then vintage::integer end as age_statement_years,

    upper(left(country, 1)) || substr(country, 2) as country,
    region,
    sub_region,

    -- Both 3/13/26 and 3/13/2026 appear in the log
    case
        when regexp_matches(tasted_on, '/\d{4}$') then try_strptime(tasted_on, '%m/%d/%Y')
        else try_strptime(tasted_on, '%m/%d/%y')
    end::date as tasted_on,

    try_cast(rating as integer) as rating,
    try_cast(buy_again as boolean) as buy_again,

    try_cast(regexp_replace(cost, '[$,\s]', '', 'g') as decimal(10, 2)) as cost_paid,
    try_cast(regexp_replace(est_retail, '[$,\s]', '', 'g') as decimal(10, 2)) as est_retail,

    lower(method) as method,
    tasting_notes,
    _row_number as source_row,
    _loaded_at as loaded_at

from source
