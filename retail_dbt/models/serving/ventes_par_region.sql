select m.region, sum(f.chiffre_affaires) as chiffre_affaires,
       sum(f.marge) as marge
from {{ ref('fact_ventes') }} f
join {{ ref('dim_magasin') }} m on f.magasin_key = m.magasin_key
group by m.region
