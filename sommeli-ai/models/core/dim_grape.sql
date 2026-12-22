select
    grape,
    wine_type,
    is_fortified,
    aromatic_character,
    style,
    body,
    acidity,
    tannin,
    sweetness
from {{ ref('stg_grapes') }}
