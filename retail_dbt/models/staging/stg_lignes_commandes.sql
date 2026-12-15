select ligne_id::bigint as ligne_id,
       commande_id::bigint as commande_id,
       produit_id::text as produit_id,
       quantite::integer as quantite,
       prix_unitaire::numeric(18, 2) as prix_unitaire,
       cout_unitaire::numeric(18, 2) as cout_unitaire
from {{ source('retail_staging', 'lignes_commandes') }}
