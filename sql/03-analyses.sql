SELECT d.annee, SUM(f.chiffre_affaires) AS ca_eur
FROM warehouse.fact_ventes f
JOIN warehouse.dim_date d ON f.date_key = d.date_key
GROUP BY d.annee ORDER BY d.annee;
