{{ config(materialized='view') }}

SELECT produit_id, TRIM(nom) AS nom, categorie, marque
FROM {{ source('retail_staging', 'produits') }}
