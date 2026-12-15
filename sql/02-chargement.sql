INSERT INTO warehouse.dim_date
SELECT TO_CHAR(d, 'YYYYMMDD')::INTEGER, d::DATE,
 EXTRACT(DAY FROM d)::INTEGER, EXTRACT(MONTH FROM d)::INTEGER,
 EXTRACT(QUARTER FROM d)::INTEGER, EXTRACT(YEAR FROM d)::INTEGER,
 EXTRACT(ISODOW FROM d)::INTEGER, EXTRACT(ISODOW FROM d) IN (6,7)
FROM GENERATE_SERIES(DATE '2025-01-01', DATE '2026-12-31',
 INTERVAL '1 DAY') AS t(d);
INSERT INTO warehouse.dim_client (client_id, nom, ville, segment)
SELECT client_id, nom, ville, segment FROM staging.clients;
INSERT INTO warehouse.dim_produit
 (produit_id, nom, categorie, sous_categorie, marque)
SELECT produit_id, nom, categorie, sous_categorie, marque
FROM staging.produits;
INSERT INTO warehouse.dim_magasin (magasin_id, nom, ville, region)
SELECT magasin_id, nom, ville, region FROM staging.magasins;

INSERT INTO warehouse.fact_ventes
 (ligne_id, commande_id, date_key, client_key, produit_key,
 magasin_key, quantite, chiffre_affaires, cout_total, marge)
SELECT l.ligne_id, c.commande_id, d.date_key, dc.client_key,
 dp.produit_key, dm.magasin_key, l.quantite,
 l.quantite * l.prix_unitaire::numeric,
 l.quantite * l.cout_unitaire::numeric,
 l.quantite * (l.prix_unitaire::numeric - l.cout_unitaire::numeric)
FROM staging.lignes_commandes l
JOIN staging.commandes c ON l.commande_id = c.commande_id
JOIN warehouse.dim_date d ON c.date_commande::date = d.date_complete
JOIN warehouse.dim_client dc ON c.client_id = dc.client_id
JOIN warehouse.dim_produit dp ON l.produit_id = dp.produit_id
JOIN warehouse.dim_magasin dm ON c.magasin_id = dm.magasin_id;