select md5('produit:' || produit_id) as produit_key,
       produit_id, nom, categorie, sous_categorie, marque
from {{ ref('stg_produits') }}
