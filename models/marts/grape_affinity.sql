-- How you've rated each grape you've tried.
with rated as (

    select * from {{ ref('int_rated_wine_grapes') }}

),

overall as (

    select sum(rating * share) / sum(share) as avg_rating from rated

)

select
    r.grape,
    count(distinct r.tasting_id) as tastings,
    sum(r.share) as weighted_tastings,
    sum(r.rating * r.share) / sum(r.share) as avg_rating,
    {{ shrunk_weight('sum(r.share)', '(sum(r.rating * r.share) / sum(r.share))', 'any_value(o.avg_rating)', var('grape_shrink_k')) }} as affinity,
    count(distinct r.tasting_id) <= 3 as is_small_sample
from rated as r
cross join overall as o
group by 1
