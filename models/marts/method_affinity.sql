-- Natural and skin-contact wines, against all rated wines. A wine can count under both.
with rated as (

    select t.rating, w.method
    from {{ ref('fct_tastings') }} as t
    inner join {{ ref('dim_wine') }} as w using (wine_key)
    where t.is_rated

),

methods as (

    select rating, trim(unnest(string_split(method, '+'))) as method
    from rated
    where method is not null

)

select
    method,
    count(*) as tastings,
    avg(rating) as avg_rating,
    {{ shrunk_weight('count(*)', 'avg(rating)', '(select avg(rating) from rated)', var('shrink_k')) }} as weight
from methods
group by 1
