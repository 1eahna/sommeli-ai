-- Grain: one wine at one tasting.
select
    tasting_id,
    wine_key,
    tasted_on,
    rating,
    rating is not null as is_rated,
    rating >= 4 as is_liked,
    buy_again,
    cost_paid,
    est_retail,
    cost,
    loaded_at
from {{ ref('int_tastings_corrected') }}
