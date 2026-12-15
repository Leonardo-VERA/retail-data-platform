-- Détecte aussi bien les lignes perdues que celles ajoutées dans les faits.
with manquantes as (
    select ligne_id from {{ source('retail_staging', 'lignes_commandes') }}
    except
    select ligne_id from {{ ref('fact_ventes') }}
), en_trop as (
    select ligne_id from {{ ref('fact_ventes') }}
    except
    select ligne_id from {{ source('retail_staging', 'lignes_commandes') }}
)
select 'manquante' as anomalie, ligne_id from manquantes
union all
select 'en trop' as anomalie, ligne_id from en_trop
