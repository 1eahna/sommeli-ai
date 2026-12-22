-- A 4-5 star wine marked "don't buy again", or a 1-2 star wine marked "buy again".
-- Worth a look, but it may be deliberate, so this only warns.
{{ config(severity='warn') }}
select tasting_id, rating, buy_again
from {{ ref('fct_tastings') }}
where (rating >= 4 and not buy_again) or (rating <= 2 and buy_again)
