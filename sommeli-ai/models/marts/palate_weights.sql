-- What pulls ratings up or down, by grape character, style, fortified type and flavor.
-- Positive = you tend to like it. Small samples shrink toward zero.
with rated as (

    select * from {{ ref('int_rated_wine_grapes') }}

),

overall as (

    select sum(rating * share) / sum(share) as avg_rating from rated

),

structure as (

    select 'aromatic_character' as signal_type, aromatic_character as signal, rating, share
    from rated where not is_fortified and aromatic_character is not null
    union all
    select 'style', style, rating, share
    from rated where not is_fortified and style is not null
    union all
    select 'fortified_style', grape, rating, share
    from rated where is_fortified
    union all
    select 'fortified_all', 'all fortified', rating, share
    from rated where is_fortified

),

structure_weights as (

    select
        s.signal_type,
        s.signal,
        sum(s.share) as n,
        sum(s.rating * s.share) / sum(s.share) as avg_rating,
        {{ shrunk_weight('sum(s.share)', '(sum(s.rating * s.share) / sum(s.share))', 'any_value(o.avg_rating)', var('shrink_k')) }} as weight
    from structure as s
    cross join overall as o
    group by 1, 2

),

flavor_counts as (

    select
        f.flavor,
        coalesce(sum(r.share) filter (where r.rating >= 4), 0) as liked,
        coalesce(sum(r.share) filter (where r.rating <= 2), 0) as disliked,
        sum(r.rating * r.share) / sum(r.share) as avg_rating
    from rated as r
    inner join {{ ref('int_grape_flavors') }} as f using (grape)
    group by 1

),

-- A flavor's share of all liked flavors, minus its share of all disliked ones
flavor_weights as (

    select
        'flavor' as signal_type,
        flavor as signal,
        liked + disliked as n,
        avg_rating,
        liked / greatest(sum(liked) over (), 1) - disliked / greatest(sum(disliked) over (), 1) as weight
    from flavor_counts
    qualify liked + disliked >= {{ var('flavor_min_count') }}

)

select * from structure_weights
union all
select * from flavor_weights
