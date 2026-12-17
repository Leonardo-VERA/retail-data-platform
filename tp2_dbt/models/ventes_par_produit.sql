{{ config(materialized='view') }}

-- Travail demandé : CA et quantités par produit (une ligne par produit_id)
SELECT produit_id, produit, categorie,
       SUM(quantite) AS quantite_vendue,
       SUM(chiffre_affaires) AS ca_total
FROM {{ ref('ventes_enrichies') }}
GROUP BY produit_id, produit, categorie
