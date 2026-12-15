select d.annee, d.mois,
       sum(f.chiffre_affaires) as chiffre_affaires,
       sum(f.marge) as marge
from {{ ref('fact_ventes') }} f
join {{ ref('dim_date') }} d on f.date_key = d.date_key
group by d.annee, d.mois
