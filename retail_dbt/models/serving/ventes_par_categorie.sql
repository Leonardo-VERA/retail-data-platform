select p.categorie, sum(f.chiffre_affaires) as chiffre_affaires,
       sum(f.marge) as marge
from {{ ref('fact_ventes') }} f
join {{ ref('dim_produit') }} p on f.produit_key = p.produit_key
group by p.categorie
