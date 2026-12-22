-- One row per wine per grape, with that grape's share of the blend.
-- A wine whose label names no known grape ("Red Blend") has no rows here.
with wines as (

    select distinct
        wine_key,
        lower(trim(regexp_replace(varietal, '\s+', ' ', 'g'))) as varietal_key,
        lower(trim(regexp_replace(wine_name, '\s+', ' ', 'g'))) as name_key
    from {{ ref('int_tastings_corrected') }}

),

blends as (

    select lower(label) as label_key, grape, share, share_is_assumed
    from {{ ref('blend_components') }}
    {% if var('legacy_scoring') %} where false {% endif %}

),

-- The varietal column wins; the wine name is only a fallback
blended as (

    select w.wine_key, b.grape, b.share, b.share_is_assumed
    from wines as w
    inner join blends as b
        on b.label_key = case
            when w.varietal_key in (select label_key from blends) then w.varietal_key
            else w.name_key
        end

),

single as (

    select
        w.wine_key,
        coalesce(
            v.grape,
            case when contains(w.varietal_key, 'tawny') then 'Tawny Port' end,
            n.grape
        ) as grape,
        1.0 as share,
        false as share_is_assumed
    from wines as w
    left join {{ ref('int_grape_labels') }} as v on w.varietal_key = v.label_key
    left join {{ ref('int_grape_labels') }} as n on w.name_key = n.label_key and n.is_alias
    where w.wine_key not in (select wine_key from blended)

),

combined as (

    select * from blended
    union all
    select * from single

)

select c.*
from combined as c
inner join {{ ref('stg_grapes') }} as g on c.grape = g.grape
