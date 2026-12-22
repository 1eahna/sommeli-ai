-- Predicted fit for every grape in the guide, including ones you haven't tried.
with weights as (

    select * from {{ ref('palate_weights') }}

),

flavor_scores as (

    select
        f.grape,
        greatest(-{{ var('flavor_cap') }}, least({{ var('flavor_cap') }},
            sum(coalesce(w.weight, 0)) * {{ var('flavor_scale') }})) as flavor_score
    from {{ ref('int_grape_flavors') }} as f
    left join weights as w on w.signal_type = 'flavor' and w.signal = f.flavor
    group by 1

),

scored as (

    select
        g.grape,
        g.wine_type,
        a.grape is not null as is_tried,
        coalesce(a.tastings, 0) as tastings,
        a.avg_rating,
        {{ var('structure_scale') }} * case
            when g.is_fortified then coalesce(fs.weight, fa.weight, 0)
            else coalesce(ac.weight, 0) + coalesce(st.weight, 0)
        end as structure_score,
        coalesce(f.flavor_score, 0) as flavor_score
    from {{ ref('dim_grape') }} as g
    left join {{ ref('grape_affinity') }} as a using (grape)
    left join flavor_scores as f using (grape)
    left join weights as ac on ac.signal_type = 'aromatic_character' and ac.signal = g.aromatic_character
    left join weights as st on st.signal_type = 'style' and st.signal = g.style
    left join weights as fs on fs.signal_type = 'fortified_style' and fs.signal = g.grape
    left join weights as fa on fa.signal_type = 'fortified_all'

)

select *, structure_score + flavor_score as score
from scored
