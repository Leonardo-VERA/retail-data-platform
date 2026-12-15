select ligne_id
from {{ ref('fact_ventes') }}
where chiffre_affaires - cout_total <> marge
