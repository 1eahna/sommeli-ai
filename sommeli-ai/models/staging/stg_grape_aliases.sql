select
    lower(trim(regexp_replace(label, '\s+', ' ', 'g'))) as label_key,
    trim(grape) as grape
from {{ ref('grape_aliases') }}
qualify row_number() over (partition by label_key order by grape) = 1
