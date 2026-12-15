select magasin_id::text as magasin_id,
       nom::text as nom,
       ville::text as ville,
       region::text as region
from {{ source('retail_staging', 'magasins') }}
