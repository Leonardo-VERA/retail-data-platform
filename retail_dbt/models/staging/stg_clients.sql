select client_id::text as client_id,
       nom::text as nom,
       ville::text as ville,
       segment::text as segment
from {{ source('retail_staging', 'clients') }}
