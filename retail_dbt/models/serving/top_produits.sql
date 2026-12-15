select p.produit_id, p.nom, sum(f.quantite) as quantite_vendue
from {{ ref('fact_ventes') }} f
join {{ ref('dim_produit') }} p on f.produit_key = p.produit_key
group by p.produit_id, p.nom
order by quantite_vendue desc, p.produit_id
limit 10
