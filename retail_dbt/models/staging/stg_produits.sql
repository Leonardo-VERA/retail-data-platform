select produit_id::text as produit_id,
       nom::text as nom,
       categorie::text as categorie,
       sous_categorie::text as sous_categorie,
       marque::text as marque,
       prix::numeric(18, 2) as prix,
       cout::numeric(18, 2) as cout
from {{ source('retail_staging', 'produits') }}
