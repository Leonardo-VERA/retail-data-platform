select m.magasin_id, m.nom, m.ville, m.region,
       sum(f.chiffre_affaires) as chiffre_affaires,
       sum(f.marge) as marge,
       round(100 * sum(f.marge) / nullif(sum(f.chiffre_affaires), 0), 2) as taux_marge_pourcent,
       count(distinct f.commande_id) as nombre_commandes,
       rank() over (order by sum(f.chiffre_affaires) desc) as rang
from {{ ref('fact_ventes') }} f
join {{ ref('dim_magasin') }} m on f.magasin_key = m.magasin_key
group by m.magasin_id, m.nom, m.ville, m.region
