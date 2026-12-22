-- Every rated tasting joined to its grapes. The scoring marts all start here.
select
    t.tasting_id,
    t.rating,
    wg.share,
    g.grape,
    g.is_fortified,
    g.aromatic_character,
    g.style
from {{ ref('int_tastings_corrected') }} as t
inner join {{ ref('int_wine_grapes') }} as wg using (wine_key)
inner join {{ ref('stg_grapes') }} as g on wg.grape = g.grape
where t.rating is not null
