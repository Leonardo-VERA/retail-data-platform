-- Contrôles finaux du TP, à exécuter dans retail_dw avec psql.
\set ON_ERROR_STOP on

SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'staging' AND table_type = 'BASE TABLE'
ORDER BY table_name;

SELECT 'dim_date' AS table_name, COUNT(*) AS lignes FROM warehouse.dim_date
UNION ALL SELECT 'dim_client', COUNT(*) FROM warehouse.dim_client
UNION ALL SELECT 'dim_produit', COUNT(*) FROM warehouse.dim_produit
UNION ALL SELECT 'dim_magasin', COUNT(*) FROM warehouse.dim_magasin
UNION ALL SELECT 'staging.lignes_commandes', COUNT(*) FROM staging.lignes_commandes
UNION ALL SELECT 'fact_ventes', COUNT(*) FROM warehouse.fact_ventes;

SELECT COUNT(*) AS incoherences_ca_cout_marge
FROM warehouse.fact_ventes
WHERE chiffre_affaires - cout_total <> marge;

SELECT (SELECT COUNT(*) FROM serving.kpi_global) AS kpi_global,
       (SELECT COUNT(*) FROM serving.ventes_mensuelles) AS mois,
       (SELECT COUNT(*) FROM serving.ventes_par_region) AS regions,
       (SELECT COUNT(*) FROM serving.ventes_par_categorie) AS categories,
       (SELECT COUNT(*) FROM serving.top_produits) AS top_produits,
       (SELECT COUNT(*) FROM serving.performance_magasins) AS magasins;

SELECT * FROM serving.kpi_global;

DO $$
DECLARE
    ca_global numeric;
BEGIN
    IF (SELECT COUNT(*) FROM information_schema.tables
        WHERE table_schema = 'staging' AND table_type = 'BASE TABLE'
          AND table_name IN ('commandes', 'lignes_commandes', 'clients', 'produits', 'magasins')) <> 5 THEN
        RAISE EXCEPTION 'Les cinq tables attendues ne sont pas présentes dans staging';
    END IF;

    IF (SELECT COUNT(*) FROM warehouse.dim_date) <> 730
       OR (SELECT COUNT(*) FROM warehouse.dim_client) <> 5000
       OR (SELECT COUNT(*) FROM warehouse.dim_produit) <> 500
       OR (SELECT COUNT(*) FROM warehouse.dim_magasin) <> 20 THEN
        RAISE EXCEPTION 'Volume inattendu dans les dimensions';
    END IF;

    IF (SELECT COUNT(*) FROM staging.commandes) <> 20000
       OR NOT EXISTS (SELECT 1 FROM staging.lignes_commandes) THEN
        RAISE EXCEPTION 'Les commandes ou leurs lignes sont absentes ou incomplètes';
    END IF;

    IF EXISTS (
        SELECT 1 FROM staging.lignes_commandes l
        FULL JOIN warehouse.fact_ventes f ON l.ligne_id = f.ligne_id
        WHERE l.ligne_id IS NULL OR f.ligne_id IS NULL
    ) THEN
        RAISE EXCEPTION 'Les lignes de commande et les faits ne correspondent pas';
    END IF;

    IF EXISTS (SELECT 1 FROM warehouse.fact_ventes
               WHERE chiffre_affaires - cout_total <> marge) THEN
        RAISE EXCEPTION 'Une marge ne correspond pas au CA moins le coût';
    END IF;

    SELECT chiffre_affaires INTO ca_global FROM serving.kpi_global;
    IF ca_global IS DISTINCT FROM (SELECT SUM(chiffre_affaires) FROM warehouse.fact_ventes)
       OR ca_global IS DISTINCT FROM (SELECT SUM(chiffre_affaires) FROM serving.ventes_mensuelles)
       OR ca_global IS DISTINCT FROM (SELECT SUM(chiffre_affaires) FROM serving.ventes_par_region)
       OR ca_global IS DISTINCT FROM (SELECT SUM(chiffre_affaires) FROM serving.ventes_par_categorie)
       OR ca_global IS DISTINCT FROM (SELECT SUM(chiffre_affaires) FROM serving.performance_magasins) THEN
        RAISE EXCEPTION 'Les agrégations ne correspondent pas au CA global';
    END IF;

    RAISE NOTICE 'Contrôles du TP réussis';
END $$;
