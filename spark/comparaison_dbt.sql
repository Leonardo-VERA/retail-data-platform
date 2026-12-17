-- TP3 : agrégations dbt (TP2) à comparer avec la couche Gold de spark/03_gold.py
-- docker compose exec -T postgres psql -U admin -d retail_dw < spark/comparaison_dbt.sql

-- 1. Par catégorie (Gold : datalake/gold/ventes_par_categorie)
SELECT categorie, quantite_vendue, ca_total,
       ROUND(marge_totale::numeric, 2) AS marge_totale
FROM dbt_retail.ventes_par_categorie
ORDER BY ca_total DESC;

-- 2. Top 10 produits en CA (Gold : datalake/gold/ventes_par_produit)
SELECT produit_id, produit, categorie, quantite_vendue, ca_total
FROM dbt_retail.ventes_par_produit
ORDER BY ca_total DESC
LIMIT 10;
