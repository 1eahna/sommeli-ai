select wine_key, grape, share, share_is_assumed
from {{ ref('int_wine_grapes') }}
