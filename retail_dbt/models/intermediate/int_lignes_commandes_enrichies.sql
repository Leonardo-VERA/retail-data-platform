select l.ligne_id,
       l.commande_id,
       c.date_commande,
       c.client_id,
       l.produit_id,
       c.magasin_id,
       l.quantite,
       {{ montant('l.quantite', 'l.prix_unitaire') }} as chiffre_affaires,
       {{ montant('l.quantite', 'l.cout_unitaire') }} as cout_total,
       {{ montant('l.quantite', 'l.prix_unitaire - l.cout_unitaire') }} as marge
from {{ ref('stg_lignes_commandes') }} l
join {{ ref('stg_commandes') }} c on l.commande_id = c.commande_id
