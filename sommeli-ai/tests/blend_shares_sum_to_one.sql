select wine_key, sum(share) as total_share
from {{ ref('bridge_wine_grape') }}
group by 1
having abs(sum(share) - 1) > 0.001
