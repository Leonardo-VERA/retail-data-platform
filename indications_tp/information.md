# TP1 Data Warehouse : ce qu'il reste à faire
 
État au 15/12/2026, 12 h 48. Fait : §1 environnement, §2 génération, §4 schéma, §5 ingestion + test doublon, §6 chargement + contrôles, 7.1 a) et b).

Mise à jour : le parcours principal et le bonus dbt ont été réalisés et testés.
Le [rendu](../docs/rendu.md), les scripts et les [preuves](../docs/captures/)
sont dans le dépôt. Les images des commandes sont des rendus de leurs sorties
textuelles réelles, les captures initiales n'ayant pas été retrouvées.
 
Ordre conseillé : **A → B → C → D → E** (le rendu est livrable après E). **F (dbt)** vient ensuite, seulement s'il reste du temps.
 
---
 
## A. Corrections dans le repo (10 min)
 
- [x] `init/01-init.sql` : ne garder que `CREATE DATABASE retail_dw;` (supprimer les lignes `docker compose ...`, sinon l'init plante au prochain `down -v` ou chez le correcteur).
- [x] `.gitignore` : corriger `.venvDM`, supprimer le doublon `.venv`. Garder : `.venv/`, `.venvDW/`, `data/`, `__pycache__/`, `.env`.
- [x] Créer `docs/captures/` et y conserver les sorties réelles et leurs rendus en image :
  - [x] `02_counts_oltp.png` (COUNT commandes = 20 000, lignes = 59 722)
  - [x] `05_ingest.png` ou `.txt` (sortie de `ingest.py`)
  - [x] `05_test_doublon.png`
  - [x] `06_controle_chargement.png` (source = cible = 59 722, 0 incohérence)
  - [x] `06_second_chargement_erreur.png` (`dim_date_pkey` déjà existante)
 
---
 
## B. §7.1 : `sql/03-analyses.sql`
 
Chaque requête : tester dans psql, puis coller sous son titre en commentaire `--`, terminer par `;`.
 
- [x] Exemple du TP : CA par année
- [x] a) CA global
- [x] b) CA par mois (23 lignes)
- [x] c) CA par région : JOIN `dim_magasin`, GROUP BY `region` (5 lignes)
- [x] d) CA par catégorie : JOIN `dim_produit`, GROUP BY `categorie` (4 lignes)
- [x] e) Top 10 produits en **quantité** : SUM(`quantite`), GROUP BY `produit_id, nom`, ORDER BY DESC LIMIT 10
- [x] f) Top 10 clients en **CA** : JOIN `dim_client`, SUM(`chiffre_affaires`), LIMIT 10
- [x] g) Marge par magasin : JOIN `dim_magasin`, SUM(`marge`) (20 lignes)
- [x] h) Panier moyen : SUM(CA) / **COUNT(DISTINCT commande_id)**, ROUND 2
- [x] i) Taux de marge : 100 × SUM(marge) / SUM(CA), ROUND 2 (jamais une moyenne de taux)
- [x] j) Classement des magasins par CA : `RANK() OVER (ORDER BY SUM(chiffre_affaires) DESC)`
- [x] Contrôle de cohérence : somme des 23 mois = CA global = somme des 5 régions = somme des 4 catégories
 
## C. §7.2 : ROLLUP (dans `03-analyses.sql`)
 
- [x] Copier la requête ROLLUP du TP à la fin du fichier
- [x] Repérer dans le résultat : sous-totaux par trimestre (`mois` NULL), par année (`trimestre` et `mois` NULL), total global (tout NULL)
- [x] Lancer tout le fichier et garder la sortie :
  `docker compose exec -T postgres psql -U admin -d retail_dw < sql/03-analyses.sql | tee docs/captures/07_analyses.txt`
 
## D. §7.3 : `sql/04-serving.sql`
 
Utiliser `CREATE OR REPLACE VIEW` (fichier relançable). Pas d'ORDER BY / LIMIT sauf dans `top_produits`.
 
- [x] `serving.kpi_global` (fourni par le TP)
- [x] `serving.ventes_mensuelles` (fourni par le TP)
- [x] `serving.ventes_par_region` (reprend 7.1 c, ajouter la marge)
- [x] `serving.ventes_par_categorie` (reprend 7.1 d, ajouter la marge)
- [x] `serving.top_produits` (reprend 7.1 e)
- [x] `serving.performance_magasins` (7.1 g + j : CA, marge, taux de marge, nb commandes, rang)
- [x] Lancer : `docker compose exec -T postgres psql -U admin -d retail_dw -v ON_ERROR_STOP=1 < sql/04-serving.sql`
- [x] Vérifier : `\dv serving.*` = 6 vues ; `SELECT * FROM serving.kpi_global;` → capture `07_serving.png`
 
---
 
## E. Rendu écrit : `docs/rendu.md` (le plus long, ne pas le laisser pour la fin)
 
### Questions à rédiger
 
- [x] **§1.3** Pourquoi isoler les traitements analytiques du système transactionnel ? (charge, verrous, modèle normalisé vs dénormalisé, historique ; s'appuyer sur OLTP vs OLAP du cours)
- [x] **§2.1** Clés et relations entre les 5 sources (commandes → clients, magasins ; lignes → commandes, produits)
- [x] **§2.1** Types, valeurs manquantes, doublons (résultats de `ingest.py` : 0 partout ; `\d` pour les types)
- [x] **§2.1** Pourquoi conserver prix de vente et coût au moment de la transaction (le catalogue change ; sinon on recalcule le passé avec les prix d'aujourd'hui)
- [x] **§3.1** Granularité choisie (ligne de commande) et justification (grain le plus fin, tout le reste s'en déduit, besoin du top produits)
- [x] **§3.1** Les 4 dimensions et leurs hiérarchies (date : jour → mois → trimestre → année ; produit : produit → sous-catégorie → catégorie ; magasin : magasin → ville → région ; client : client → ville, segment)
- [x] **§3.1** Clés métier vs clés de substitution, et leur rôle
- [x] **§3.1** Classement des mesures : additives (quantité, CA, coût, marge), semi-additive (stock), non additives (prix unitaire, taux de marge)
- [x] **§3.2** Dimension dégénérée : expliquer `commande_id` dans les faits
- [x] **§4** Pourquoi charger les dimensions avant les faits ? (les FK des faits pointent vers les clés des dims)
- [x] **§4** Pourquoi une contrainte UNIQUE sur `ligne_id` ? (garantit le grain, empêche un double chargement)
- [x] **§4** Différence staging / warehouse / serving
- [x] **§5** Identifier acquisition / contrôle / ingestion dans `ingest.py` + résultat du test doublon
- [x] **§6** Pourquoi une seconde exécution échoue (contraintes UNIQUE/PK) → capture de l'erreur ; ouverture : idempotence au TP2
- [x] **§7.2** Interprétation du ROLLUP (sous-totaux et total)
 
### Schémas et matrice
 
- [x] **Schéma en étoile** (image ou diagramme : dbdiagram.io, draw.io, ou ER Diagram de DBeaver sur `retail_dw.warehouse`)
- [x] **Schéma en flocon** : `dim_produit` → `dim_sous_categorie` → `dim_categorie`
- [x] **Comparaison étoile / flocon** : nombre de jointures, redondance, simplicité des requêtes ; conclusion : on garde l'étoile
- [x] **Matrice BUS** complétée :
 
| Processus | Date | Produit | Client | Magasin | Fournisseur |
|---|---|---|---|---|---|
| Ventes | X | X | X | X | |
| Stocks | X | X | | X | |
| Achats | X | X | | X | X |
| Retours | X | X | X | X | |
 
  Les hypothèses et la notion de dimension conforme sont expliquées dans `docs/rendu.md`.
 
### Finitions
 
- [x] `README.md` : section « Lancer le projet » avec l'ordre des commandes (`docker compose up -d` → `generate.py` → `01-schema.sql` → `ingest.py` → `02` → `03` → `04`)
- [x] Vérifications finales du TP (§8), à cocher avec une capture :
  - [x] 5 tables dans `staging`
  - [x] `dim_date` = 730, `dim_client` = 5 000, `dim_produit` = 500, `dim_magasin` = 20
  - [x] `fact_ventes` = `lignes_commandes` = 59 722
  - [x] 0 incohérence CA − coût = marge
  - [x] vues `serving` interrogeables, montants en euros HT
- [x] Test de bout en bout depuis zéro : README rejoué dans une instance Docker isolée et un environnement Python neufs ; l'instance temporaire a ensuite été supprimée, sans toucher au volume du TP.
- [x] `docker compose stop` (et non `down -v`) une fois fini, pour garder les données pour le TP2
 
---
 
## F. Bonus dbt (après le rendu, ou s'il reste du temps)
 
Détail dans le doc « TP1 Data Warehouse : architecture dbt ».
 
- [x] Projet `retail_dbt` créé et configuré, `dbt-postgres` installé dans un environnement temporaire, profil sur `retail_dw`, `dbt debug` OK
- [x] `models/staging/_sources.yml` : 5 sources du schéma `staging`, tests `unique` / `not_null` / `relationships`
- [x] Macro `generate_schema_name` (schémas `dbt_stg`, `dbt_int`, `dbt_warehouse`, `dbt_serving` séparés du SQL pur)
- [x] 5 modèles `stg_*` (vues)
- [x] `int_lignes_commandes_enrichies` + macro `montant()`
- [x] Seed `jours_feries_fr.csv` + `dim_date` + 3 dims + `fact_ventes`, avec tests
- [x] 6 vues serving + test de comparaison avec `serving.kpi_global`
- [x] `dbt docs generate` → graphe du lineage extrait du manifeste
 
