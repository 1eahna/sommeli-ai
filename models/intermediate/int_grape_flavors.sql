-- Splits each grape's flavor list into one row per flavor.
select
    grape,
    lower(trim(flavor)) as flavor
from (
    select grape, unnest(string_split(flavors, ',')) as flavor
    from {{ ref('stg_grapes') }}
)
where trim(flavor) != ''
