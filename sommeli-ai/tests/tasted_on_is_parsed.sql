-- A date was written down but couldn't be read
select r.tasting_id, r.tasted_on
from {{ source('raw', 'tastings') }} as r
inner join {{ ref('stg_tastings') }} as s using (tasting_id)
where r.tasted_on is not null and s.tasted_on is null
