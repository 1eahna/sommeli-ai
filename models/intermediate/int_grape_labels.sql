-- Every label that can point to a grape, with the best match kept:
-- 1 a hand-written alias, 2 the guide's full name, 3 part of it ("Syrah" in "Syrah / Shiraz").
with full_names as (

    select lower(grape) as label_key, grape, 2 as priority, guide_order, 0 as part_order
    from {{ ref('stg_grapes') }}

),

name_parts as (

    select
        grape,
        guide_order,
        unnest(string_split(regexp_replace(grape, '\s*\(.*?\)', '', 'g'), '/')) as part,
        generate_subscripts(string_split(regexp_replace(grape, '\s*\(.*?\)', '', 'g'), '/'), 1) as part_order
    from {{ ref('stg_grapes') }}

    union all

    select grape, guide_order, regexp_extract(grape, '\((.*?)\)', 1), 99
    from {{ ref('stg_grapes') }}

),

candidates as (

    select label_key, grape, 1 as priority, 0 as guide_order, 0 as part_order
    from {{ ref('stg_grape_aliases') }}
    union all
    select * from full_names
    union all
    select lower(trim(part)), grape, 3, guide_order, part_order from name_parts
    where trim(part) != ''

)

select label_key, grape, priority = 1 as is_alias
from candidates
qualify row_number() over (partition by label_key order by priority, guide_order, part_order) = 1
