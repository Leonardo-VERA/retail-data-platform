-- Les montants sont exprimés en euros HT. Les vues sont relançables.
CREATE OR REPLACE VIEW serving.kpi_global AS
SELECT SUM(chiffre_affaires) AS chiffre_affaires,
       SUM(cout_total) AS cout_total,
       SUM(marge) AS marge_totale,
       COUNT(DISTINCT commande_id) AS nombre_commandes,
       COUNT(DISTINCT client_key) AS nombre_clients,
       SUM(quantite) AS quantite_vendue,
       ROUND(SUM(chiffre_affaires) / NULLIF(COUNT(DISTINCT commande_id), 0), 2)
           AS panier_moyen
FROM warehouse.fact_ventes;

CREATE OR REPLACE VIEW serving.ventes_mensuelles AS
SELECT d.annee, d.mois, SUM(f.chiffre_affaires) AS chiffre_affaires,
       SUM(f.marge) AS marge
FROM warehouse.fact_ventes f
JOIN warehouse.dim_date d ON f.date_key = d.date_key
GROUP BY d.annee, d.mois;

CREATE OR REPLACE VIEW serving.ventes_par_region AS
SELECT m.region, SUM(f.chiffre_affaires) AS chiffre_affaires,
       SUM(f.marge) AS marge
FROM warehouse.fact_ventes f
JOIN warehouse.dim_magasin m ON f.magasin_key = m.magasin_key
GROUP BY m.region;

CREATE OR REPLACE VIEW serving.ventes_par_categorie AS
SELECT p.categorie, SUM(f.chiffre_affaires) AS chiffre_affaires,
       SUM(f.marge) AS marge
FROM warehouse.fact_ventes f
JOIN warehouse.dim_produit p ON f.produit_key = p.produit_key
GROUP BY p.categorie;

CREATE OR REPLACE VIEW serving.top_produits AS
SELECT p.produit_id, p.nom, SUM(f.quantite) AS quantite_vendue
FROM warehouse.fact_ventes f
JOIN warehouse.dim_produit p ON f.produit_key = p.produit_key
GROUP BY p.produit_id, p.nom
ORDER BY quantite_vendue DESC, p.produit_id
LIMIT 10;

CREATE OR REPLACE VIEW serving.performance_magasins AS
SELECT m.magasin_id, m.nom, m.ville, m.region,
       SUM(f.chiffre_affaires) AS chiffre_affaires,
       SUM(f.marge) AS marge,
       ROUND(100 * SUM(f.marge) / NULLIF(SUM(f.chiffre_affaires), 0), 2)
           AS taux_marge_pourcent,
       COUNT(DISTINCT f.commande_id) AS nombre_commandes,
       RANK() OVER (ORDER BY SUM(f.chiffre_affaires) DESC) AS rang
FROM warehouse.fact_ventes f
JOIN warehouse.dim_magasin m ON f.magasin_key = m.magasin_key
GROUP BY m.magasin_id, m.nom, m.ville, m.region;
