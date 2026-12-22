-- One row per grape (or wine style that behaves like one, such as tawny port).
select
    trim(grape) as grape,
    wine_type,
    contains(lower(wine_type), 'fortified') as is_fortified,
    aromatic_character,
    style,
    body,
    acidity,
    tannin,
    sweetness,
    flavors,
    _row_number as guide_order
from {{ source('raw', 'grape_guide') }}
