select sum(chiffre_affaires) as chiffre_affaires,
       sum(cout_total) as cout_total,
       sum(marge) as marge_totale,
       count(distinct commande_id) as nombre_commandes,
       count(distinct client_key) as nombre_clients,
       sum(quantite) as quantite_vendue,
       round(sum(chiffre_affaires) / nullif(count(distinct commande_id), 0), 2) as panier_moyen
from {{ ref('fact_ventes') }}
