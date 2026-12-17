-- TP2 : vérifications du schéma dbt_retail et comparaison avec les vues serving (TP1)
-- docker compose exec -T postgres psql -U admin -d retail_dw < tp2_dbt/comparaison_serving.sql

-- 1. Objets créés par dbt : des vues et une table
SELECT table_name, table_type
FROM information_schema.tables
WHERE table_schema = 'dbt_retail'
ORDER BY table_name;

-- 2. Requête du TP
SELECT * FROM dbt_retail.ventes_par_categorie
ORDER BY ca_total DESC;

-- 3. CA et marge par catégorie : dbt_retail contre serving
--    cout_unitaire est un flottant dans staging, d'où l'arrondi de la marge dbt
SELECT s.categorie,
       s.chiffre_affaires AS ca_serving,
       d.ca_total AS ca_dbt,
       s.marge AS marge_serving,
       ROUND(d.marge_totale::numeric, 2) AS marge_dbt
FROM serving.ventes_par_categorie s
JOIN dbt_retail.ventes_par_categorie d USING (categorie)
ORDER BY s.chiffre_affaires DESC;

-- 4. Top 10 produits en quantité : dbt_retail contre serving
SELECT s.produit_id, s.nom,
       s.quantite_vendue AS qte_serving,
       d.quantite_vendue AS qte_dbt
FROM serving.top_produits s
JOIN dbt_retail.ventes_par_produit d USING (produit_id)
ORDER BY s.quantite_vendue DESC, s.produit_id;
