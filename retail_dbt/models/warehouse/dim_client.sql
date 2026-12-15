select md5('client:' || client_id) as client_key,
       client_id, nom, ville, segment
from {{ ref('stg_clients') }}
