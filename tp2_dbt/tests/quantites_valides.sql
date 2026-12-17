-- Test métier : il réussit si aucune ligne n'a une quantité nulle ou négative
SELECT * FROM {{ ref('ventes_enrichies') }}
WHERE quantite <= 0 OR quantite IS NULL
