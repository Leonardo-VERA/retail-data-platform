select commande_id::bigint as commande_id,
       client_id::text as client_id,
       magasin_id::text as magasin_id,
       date_commande::date as date_commande
from {{ source('retail_staging', 'commandes') }}
