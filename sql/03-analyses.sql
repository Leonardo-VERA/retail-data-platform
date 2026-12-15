-- Exemple : chiffre d'affaires par année
SELECT d.annee, SUM(f.chiffre_affaires) AS ca_eur
FROM warehouse.fact_ventes f
JOIN warehouse.dim_date d ON f.date_key = d.date_key
GROUP BY d.annee ORDER BY d.annee;


-- =========================================
-- 7.1 a) CA global
-- =========================================
-- indice : SUM(chiffre_affaires) sur fact_ventes, aucune jointure
SELECT SUM(chiffre_affaires) AS ca_global_eur
FROM warehouse.fact_ventes;


-- 7.1 b) CA par mois
-- indice : JOIN dim_date, GROUP BY annee, mois, ORDER BY annee, mois
SELECT d.annee AS annee, d.mois AS mois, SUM(f.chiffre_affaires) AS ca_mensuel_eur
FROM warehouse.fact_ventes f
JOIN warehouse.dim_date d
ON f.date_key = d.date_key
GROUP BY d.annee, d.mois
ORDER BY d.annee, d.mois;

-- 7.1 c) CA par région
-- indice : JOIN dim_magasin (c'est le magasin qui porte la région)
SELECT m.region, SUM(f.chiffre_affaires) AS ca_eur
FROM warehouse.fact_ventes f
JOIN warehouse.dim_magasin m ON f.magasin_key = m.magasin_key
GROUP BY m.region
ORDER BY m.region;

-- 7.1 d) CA par catégorie
-- indice : JOIN dim_produit
SELECT p.categorie, SUM(f.chiffre_affaires) AS ca_eur
FROM warehouse.fact_ventes f
JOIN warehouse.dim_produit p ON f.produit_key = p.produit_key
GROUP BY p.categorie
ORDER BY p.categorie;

-- 7.1 e) Top 10 produits (quantité)
-- indice : SUM(quantite), ORDER BY ... DESC LIMIT 10, group by produit_id + nom
SELECT p.produit_id, p.nom, SUM(f.quantite) AS quantite_vendue
FROM warehouse.fact_ventes f
JOIN warehouse.dim_produit p ON f.produit_key = p.produit_key
GROUP BY p.produit_id, p.nom
ORDER BY quantite_vendue DESC, p.produit_id
LIMIT 10;

-- 7.1 f) Top 10 clients (CA)
-- indice : même logique avec dim_client et SUM(chiffre_affaires)
SELECT c.client_id, c.nom, SUM(f.chiffre_affaires) AS ca_eur
FROM warehouse.fact_ventes f
JOIN warehouse.dim_client c ON f.client_key = c.client_key
GROUP BY c.client_id, c.nom
ORDER BY ca_eur DESC, c.client_id
LIMIT 10;

-- 7.1 g) Marge par magasin
-- indice : JOIN dim_magasin, SUM(marge)
SELECT m.magasin_id, m.nom, SUM(f.marge) AS marge_eur
FROM warehouse.fact_ventes f
JOIN warehouse.dim_magasin m ON f.magasin_key = m.magasin_key
GROUP BY m.magasin_id, m.nom
ORDER BY m.magasin_id;

-- 7.1 h) Panier moyen
-- indice : SUM(chiffre_affaires) / COUNT(DISTINCT commande_id), ROUND(..., 2)
SELECT ROUND(SUM(chiffre_affaires) / NULLIF(COUNT(DISTINCT commande_id), 0), 2)
       AS panier_moyen_eur
FROM warehouse.fact_ventes;

-- 7.1 i) Taux de marge
-- indice : 100 * SUM(marge) / SUM(chiffre_affaires), ROUND(..., 2)
SELECT ROUND(100 * SUM(marge) / NULLIF(SUM(chiffre_affaires), 0), 2)
       AS taux_marge_pourcent
FROM warehouse.fact_ventes;

-- 7.1 j) Classement des magasins par CA
-- indice : RANK() OVER (ORDER BY SUM(chiffre_affaires) DESC)
SELECT m.magasin_id, m.nom, SUM(f.chiffre_affaires) AS ca_eur,
       RANK() OVER (ORDER BY SUM(f.chiffre_affaires) DESC) AS rang
FROM warehouse.fact_ventes f
JOIN warehouse.dim_magasin m ON f.magasin_key = m.magasin_key
GROUP BY m.magasin_id, m.nom
ORDER BY rang, m.magasin_id;

-- Contrôle : les agrégations par mois, région et catégorie couvrent le même CA.
WITH global AS (
    SELECT SUM(chiffre_affaires) AS ca FROM warehouse.fact_ventes
), mensuel AS (
    SELECT d.annee, d.mois, SUM(f.chiffre_affaires) AS ca
    FROM warehouse.fact_ventes f
    JOIN warehouse.dim_date d ON f.date_key = d.date_key
    GROUP BY d.annee, d.mois
), regional AS (
    SELECT m.region, SUM(f.chiffre_affaires) AS ca
    FROM warehouse.fact_ventes f
    JOIN warehouse.dim_magasin m ON f.magasin_key = m.magasin_key
    GROUP BY m.region
), categorie AS (
    SELECT p.categorie, SUM(f.chiffre_affaires) AS ca
    FROM warehouse.fact_ventes f
    JOIN warehouse.dim_produit p ON f.produit_key = p.produit_key
    GROUP BY p.categorie
)
SELECT global.ca AS ca_global,
       (SELECT SUM(ca) FROM mensuel) AS ca_mois,
       (SELECT SUM(ca) FROM regional) AS ca_regions,
       (SELECT SUM(ca) FROM categorie) AS ca_categories
FROM global;

-- 7.2 ROLLUP année > trimestre > mois
-- mois NULL : trimestre ; trimestre et mois NULL : année ; tous NULL : total.
SELECT d.annee, d.trimestre, d.mois, SUM(f.chiffre_affaires) AS ca
FROM warehouse.fact_ventes f
JOIN warehouse.dim_date d ON f.date_key = d.date_key
GROUP BY ROLLUP(d.annee, d.trimestre, d.mois)
ORDER BY d.annee, d.trimestre, d.mois;
