{{ config(materialized='view') }}

SELECT categorie, SUM(quantite) AS quantite_vendue,
       SUM(chiffre_affaires) AS ca_total,
       SUM(marge) AS marge_totale
FROM {{ ref('ventes_enrichies') }}
GROUP BY categorie
