select md5('magasin:' || magasin_id) as magasin_key,
       magasin_id, nom, ville, region
from {{ ref('stg_magasins') }}
