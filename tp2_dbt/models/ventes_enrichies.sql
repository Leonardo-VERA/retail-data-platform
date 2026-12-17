{{ config(materialized='table') }}

-- Une ligne par ligne de commande, avec le produit et les montants calculés
SELECT l.ligne_id, l.commande_id, l.produit_id,
       p.nom AS produit, p.categorie, l.quantite,
       l.quantite * l.prix_unitaire AS chiffre_affaires,
       l.quantite * l.cout_unitaire AS cout_total,
       l.quantite * (l.prix_unitaire - l.cout_unitaire) AS marge
FROM {{ source('retail_staging', 'lignes_commandes') }} l
JOIN {{ ref('stg_produits') }} p ON l.produit_id = p.produit_id
