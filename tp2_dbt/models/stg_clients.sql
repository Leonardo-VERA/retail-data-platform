{{ config(materialized='view') }}

SELECT client_id, TRIM(nom) AS nom, ville, segment
FROM {{ source('retail_staging', 'clients') }}
