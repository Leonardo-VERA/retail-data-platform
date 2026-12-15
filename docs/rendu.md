# TP1 — Construction d’un Data Warehouse

RetailMarket est une entreprise fictive. Les données utilisées sont synthétiques
et tous les montants présentés sont en **euros hors taxes**. L'architecture est
de type ELT : sources PostgreSQL, CSV et JSON → acquisition et contrôles Python →
`staging` → transformations SQL dans `warehouse` → vues `serving`.

## 1.3. Séparer transactionnel et analytique

Le système transactionnel (OLTP) enregistre les commandes et privilégie des
écritures rapides, des transactions courtes et l'intégrité des données. Les
requêtes analytiques (OLAP) lisent et agrègent au contraire beaucoup de lignes.
Les exécuter directement sur l'OLTP consommerait des ressources et pourrait
perturber les transactions par contention ou verrous. Un entrepôt séparé permet
de les traiter sans faire peser cette charge sur l'application commerciale.

Le modèle OLTP est généralement normalisé pour faciliter les mises à jour ; le
modèle dimensionnel regroupe les attributs utiles à l'analyse et simplifie les
jointures. L'entrepôt constitue aussi un emplacement pour conserver un historique
adapté aux analyses. Dans ce TP, les montants des transactions sont conservés,
mais les changements d'attributs des dimensions ne sont pas encore historisés.

## 2.1. Sources, clés et qualité

| Source | Format | Clé métier | Relations |
|---|---|---|---|
| Commandes | PostgreSQL | `commande_id` | `client_id` → clients ; `magasin_id` → magasins |
| Lignes de commande | PostgreSQL | `ligne_id` | `commande_id` → commandes ; `produit_id` → produits |
| Produits | CSV | `produit_id` | Une ligne de commande désigne un produit |
| Clients | JSON | `client_id` | Une commande désigne un client |
| Magasins | CSV | `magasin_id` | Une commande désigne un magasin |

Une commande peut contenir plusieurs lignes. La clé étrangère SQL entre les
lignes et les commandes est créée dans l'OLTP ; les relations vers les fichiers
externes sont vérifiées par `ingest.py`, puisqu'elles ne sont pas des clés
étrangères dans cette base. Les tables `staging` sont créées par Pandas et ne
portent pas automatiquement ces contraintes.

Les types réellement observés dans `staging` sont les suivants : identifiants
de commande et de ligne ainsi que quantités en `bigint`, identifiants des
référentiels et libellés en `text`, date de commande en `date`, prix générés en
`bigint` et coûts en `double precision`. Le détail est dans
[02_types.txt](captures/02_types.txt). Dans les faits, CA, coût et marge sont en
`numeric(18,2)`, type décimal approprié aux montants. Pour une application
réelle, il serait préférable de stocker les prix et coûts en décimal dès la
source afin d'éviter les approximations des flottants.

La génération produit 20 000 commandes, 59 722 lignes de commande, 5 000 clients,
500 produits et 20 magasins. Sur les données contrôlées, aucun champ n'est
manquant et aucune ligne n'est entièrement dupliquée ; les clés métier sont
aussi non nulles et uniques. Voir [02_counts_oltp.txt](captures/02_counts_oltp.txt)
et [05_ingest.txt](captures/05_ingest.txt). Les contrôles de valeurs manquantes
pour tous les champs sont affichés ; le script impose explicitement la non-nullité
des clés, en plus des autres contrôles métier.

Le prix de vente et le coût doivent être conservés **au moment de la vente** : le
catalogue peut changer ensuite. Sinon, recalculer une vente passée avec les prix
ou coûts courants modifierait artificiellement son CA et sa marge historiques.

## 3.1. Grain, dimensions et mesures

Le processus choisi est la vente, au grain d'**une ligne de commande** : chaque
fait correspond à un produit et une quantité vendus sur une commande. Ce grain
permet de calculer les indicateurs par produit ou par commande et de les agréger
ensuite par jour, magasin, client, catégorie ou région. Un grain mensuel ou par
commande ferait perdre les détails nécessaires au classement des produits.

| Dimension | Hiérarchies ou axes d'analyse |
|---|---|
| Date | jour → mois → trimestre → année |
| Produit | produit → sous-catégorie → catégorie ; marque |
| Magasin | magasin → ville → région |
| Client | client → ville ; segment comme axe indépendant |

Les clés métier (`client_id`, `produit_id`, `magasin_id`, `ligne_id`) identifient
les objets dans les sources. Les clés de substitution `client_key`,
`produit_key`, `magasin_key` et `vente_key` sont générées dans l'entrepôt et
servent notamment aux jointures et aux références des faits. Elles rendent le
modèle moins dépendant des identifiants sources. `date_key` est un cas
particulier : c'est une clé entière dérivée de la date, de la forme `AAAAMMJJ`,
et non une clé `IDENTITY` arbitraire.

| Mesure | Classe | Utilisation |
|---|---|---|
| Quantité, CA, coût total, marge | Additives | Somme sur les lignes et dimensions pertinentes |
| Stock | Semi-additive | Somme entre magasins ou produits compatibles à une date donnée, mais pas entre dates successives |
| Prix unitaire | Non additive | À analyser avec une moyenne adaptée, par exemple pondérée par les quantités |
| Taux de marge | Non additive | `100 × somme des marges / somme du CA`, pas une somme ni une moyenne simple des taux |

Le stock est cité pour la classification mais n'est pas chargé dans ce TP.

## 3.2. Schéma en étoile

```mermaid
erDiagram
    DIM_DATE ||--o{ FACT_VENTES : date_key
    DIM_CLIENT ||--o{ FACT_VENTES : client_key
    DIM_PRODUIT ||--o{ FACT_VENTES : produit_key
    DIM_MAGASIN ||--o{ FACT_VENTES : magasin_key
    DIM_DATE {
        int date_key PK
        date date_complete
        int jour
        int mois
        int trimestre
        int annee
    }
    DIM_CLIENT {
        bigint client_key PK
        string client_id
        string nom
        string ville
        string segment
    }
    DIM_PRODUIT {
        bigint produit_key PK
        string produit_id
        string nom
        string sous_categorie
        string categorie
        string marque
    }
    DIM_MAGASIN {
        bigint magasin_key PK
        string magasin_id
        string nom
        string ville
        string region
    }
    FACT_VENTES {
        bigint vente_key PK
        bigint ligne_id
        bigint commande_id
        int date_key FK
        bigint client_key FK
        bigint produit_key FK
        bigint magasin_key FK
        int quantite
        numeric chiffre_affaires
        numeric cout_total
        numeric marge
    }
```

`commande_id` est une **dimension dégénérée** : cet identifiant métier est
conservé directement dans les faits, sans table de dimension descriptive dédiée.
Il permet notamment de compter les commandes distinctes pour le panier moyen.

## 3.3. Matrice BUS

| Processus | Date | Produit | Client | Magasin | Fournisseur |
|---|---|---|---|---|---|
| Ventes | X | X | X | X | |
| Stocks | X | X | | X | |
| Achats | X | X | | X | X |
| Retours | X | X | X | X | |

Hypothèses : les stocks sont observés par date, produit et magasin ; les achats
réapprovisionnent un magasin depuis un fournisseur ; les retours sont reliés au
client et au magasin. D'autres besoins pourraient justifier des axes
supplémentaires. Une **dimension conforme** emploie des définitions et attributs
communs entre processus : une même dimension Date ou Produit permet ainsi de
comparer ventes, stocks, achats et retours sur des axes cohérents.

## 3.4. Variante en flocon

```mermaid
erDiagram
    DIM_CATEGORIE ||--o{ DIM_SOUS_CATEGORIE : regroupe
    DIM_SOUS_CATEGORIE ||--o{ DIM_PRODUIT : regroupe
    DIM_PRODUIT ||--o{ FACT_VENTES : produit_key
    DIM_CATEGORIE {
        bigint categorie_key PK
        string categorie
    }
    DIM_SOUS_CATEGORIE {
        bigint sous_categorie_key PK
        bigint categorie_key FK
        string sous_categorie
    }
    DIM_PRODUIT {
        bigint produit_key PK
        bigint sous_categorie_key FK
        string produit_id
        string nom
        string marque
    }
```

Dans cette variante proposée, les libellés de catégorie et sous-catégorie sont
moins répétés et se maintiennent dans leurs propres tables. Pour agréger les faits
par catégorie, elle demande trois jointures au lieu d'une dans l'étoile : faits →
produit → sous-catégorie → catégorie. L'étoile est plus simple à interroger pour
la BI ; elle est conservée pour l'implémentation du TP. Le flocon n'est pas créé
dans la base.

## 4. Implémentation physique

Les dimensions sont alimentées avant les faits car ces derniers référencent
leurs clés par des clés étrangères. Le chargement traduit les identifiants métier
des sources en clés de dimension existantes. La contrainte `UNIQUE` sur
`fact_ventes.ligne_id` protège le grain : une ligne source ne peut être chargée
deux fois dans les faits. Les clés étrangères imposent l'existence des dimensions
référencées.

`staging` centralise les données sources avant transformation ; `warehouse`
contient les dimensions, les faits et les mesures calculées ; `serving` expose
des vues destinées aux analyses, tableaux de bord et API. Les deux premiers
schémas et leurs tables sont créés par `01-schema.sql`, puis les faits sont
alimentés par `02-chargement.sql` après l'ingestion.

## 5. Acquisition, qualité et ingestion

Dans `ingest.py`, l'**acquisition** correspond aux lectures SQL, CSV et JSON dans
les DataFrames. Les **contrôles** affichent dimensions, valeurs manquantes et
doublons, puis vérifient les clés, quantités, prix et coûts ainsi que les
relations entre sources. L'**ingestion** charge les cinq DataFrames dans
`staging` avec `to_sql`, dans une transaction. Les contrôles s'exécutent avant
le chargement.

Le [test de doublon](captures/05_test_doublon.txt) travaille sur une copie :
ajouter une ligne fait passer de 5 000 à 5 001 clients et le contrôle d'unicité
détecte le doublon. Le script de test intercepte l'erreur attendue ; aucune
ingestion n'est exécutée depuis cette copie et le DataFrame original reste
valide.

## 6. Chargement et contrôles

Pour chaque ligne, le CA vaut quantité × prix unitaire, le coût total vaut
quantité × coût unitaire et la marge vaut CA − coût total. Dans le résultat
[06_controle_chargement.txt](captures/06_controle_chargement.txt), la source et
la cible comptent chacune 59 722 lignes et aucune marge n'est incohérente.

Une deuxième exécution de `02-chargement.sql` échoue dès l'insertion des dates :
la clé `20250101` existe déjà et viole `dim_date_pkey`. La sortie réelle est dans
[06_second_chargement_erreur.txt](captures/06_second_chargement_erreur.txt).
Le script n'est donc pas idempotent : il ne faut pas le relancer sur une base
déjà chargée. Les contraintes d'unicité des autres dimensions et de `ligne_id`
empêcheraient aussi la réinsertion correspondante. Un chargement idempotent et
l'historisation seront abordés au TP suivant.

## 7. Analyses et restitution

Les requêtes sont dans [03-analyses.sql](../sql/03-analyses.sql) et leur sortie
complète dans [07_analyses.txt](captures/07_analyses.txt). Principaux résultats :

| Indicateur | Résultat |
|---|---:|
| CA global | 140 538 248,00 € |
| Coût total | 90 567 952,36 € |
| Marge totale | 49 970 295,64 € |
| Taux de marge sur CA | 35,56 % |
| Commandes distinctes | 20 000 |
| Clients ayant commandé | 4 905 |
| Quantité vendue | 179 043 |
| Panier moyen | 7 026,91 € |

La somme des 23 mois, celle des cinq régions et celle des quatre catégories
donnent chacune 140 538 248,00 €, comme le CA global. Le produit le plus vendu
est `P0390` avec 507 unités ; le magasin `M009` est premier en CA avec
7 521 818,00 €. Le classement produit utilise les quantités et le classement
client le CA. Le taux de marge est un rapport de sommes.

### 7.2. ROLLUP

`ROLLUP(année, trimestre, mois)` restitue les mois puis remonte dans la
hiérarchie : `mois` NULL signale un sous-total trimestriel ; `trimestre` et
`mois` NULL signalent un total annuel ; les trois colonnes NULL signalent le
total général. Par exemple, le premier trimestre 2025 totalise 18 015 538,00 €,
l'année 2025 73 652 904,00 €, et le total général 140 538 248,00 €. Le
quatrième trimestre 2026 est incomplet, les ventes générées s'arrêtant au 30
novembre 2026.

### 7.3. Vues de restitution

[04-serving.sql](../sql/04-serving.sql) crée ou remplace `kpi_global`,
`ventes_mensuelles`, `ventes_par_region`, `ventes_par_categorie`, `top_produits`
et `performance_magasins`. Les vues régionales et par catégorie incluent CA et
marge ; les performances magasin incluent taux de marge, nombre de commandes et
rang. Voir [07_serving.txt](captures/07_serving.txt).

## 8. Vérifications finales

- [x] Cinq tables attendues dans `staging`.
- [x] Dimensions : 730 dates, 5 000 clients, 500 produits et 20 magasins.
- [x] Source et faits : 59 722 lignes ; les identifiants des lignes correspondent.
- [x] Zéro incohérence entre CA, coût et marge.
- [x] Six vues `serving` interrogeables ; montants en euros HT.
- [x] Parcours complet rejoué avec une nouvelle base et un environnement Python
  neuf, dans une instance Docker isolée : voir
  [08_test_depuis_zero.txt](captures/08_test_depuis_zero.txt).

Les résultats sont vérifiables avec [05-controles.sql](../sql/05-controles.sql)
et dans [08_verifications.txt](captures/08_verifications.txt). Les fichiers
`captures/*.txt` sont les sorties réelles des commandes, conservées comme
preuves textuelles ; l'ingestion documentée provient de la reconstruction isolée.

## Bonus : projet dbt

Le projet [retail_dbt](../retail_dbt/) reprend le parcours dans des schémas
distincts : cinq vues de staging dans `dbt_stg`, une vue d'enrichissement dans
`dbt_int`, quatre dimensions et une table de faits dans `dbt_warehouse`, puis
six vues dans `dbt_serving`. La macro `montant` calcule les montants à partir de
la quantité et d'un prix ou coût unitaire. Le seed de jours fériés nationaux
métropolitains pour 2025–2026 enrichit la dimension Date.

Les clés de dimension dbt sont des empreintes déterministes des clés métier :
elles sont indépendantes des clés `IDENTITY` de l'entrepôt SQL initial. Les
modèles dbt restent donc séparés de ceux du parcours SQL. Les sources et les
clés des dimensions et faits sont contrôlées par des tests d'unicité, de
non-nullité et de relation ; d'autres tests vérifient les lignes et les marges.
Le test des KPI et la comparaison des cinq autres vues valident les résultats
par rapport à la couche SQL initiale.

Le profil est valide, deux constructions successives ont réussi, et la dernière
comprend **53 tests de données**, tous réussis : voir
[dbt_debug.txt](captures/dbt_debug.txt), [dbt_build.txt](captures/dbt_build.txt)
et [dbt_docs.txt](captures/dbt_docs.txt). Le [graphe de dépendances](captures/dbt_lineage.png)
est extrait du manifeste dbt. Les commandes permettant de régénérer et consulter
la documentation interactive figurent dans le [README](../README.md).
