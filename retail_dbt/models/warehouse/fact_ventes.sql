select md5('vente:' || l.ligne_id::text) as vente_key,
       l.ligne_id,
       l.commande_id,
       d.date_key,
       c.client_key,
       p.produit_key,
       m.magasin_key,
       l.quantite,
       l.chiffre_affaires::numeric(18, 2) as chiffre_affaires,
       l.cout_total::numeric(18, 2) as cout_total,
       l.marge::numeric(18, 2) as marge
from {{ ref('int_lignes_commandes_enrichies') }} l
join {{ ref('dim_date') }} d on l.date_commande = d.date_complete
join {{ ref('dim_client') }} c on l.client_id = c.client_id
join {{ ref('dim_produit') }} p on l.produit_id = p.produit_id
join {{ ref('dim_magasin') }} m on l.magasin_id = m.magasin_id
