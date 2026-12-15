-- Un test dbt réussit si cette comparaison ne renvoie aucune ligne.
select 'Les indicateurs dbt diffèrent de serving.kpi_global' as anomalie
from {{ ref('kpi_global') }} d
full join {{ source('sql_serving', 'kpi_global') }} s on true
where d.chiffre_affaires is distinct from s.chiffre_affaires
   or d.cout_total is distinct from s.cout_total
   or d.marge_totale is distinct from s.marge_totale
   or d.nombre_commandes is distinct from s.nombre_commandes
   or d.nombre_clients is distinct from s.nombre_clients
   or d.quantite_vendue is distinct from s.quantite_vendue
   or d.panier_moyen is distinct from s.panier_moyen
