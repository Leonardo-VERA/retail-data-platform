# **Construction d’un Data Warehouse**
## Objectifs pédagogiques

- Distinguer OLTP et OLAP et analyser les sources de données
- Appliquer la démarche Kimball : processus métier, granularité, dimensions et faits
- Construire et alimenter un schéma en étoile sous PostgreSQL.
- Contrôler la qualité des données et produire des indicateurs décisionnels en SQL
- Préparer une couche de restitution réutilisable en BI et dans une API Web

## Architecture

Les commandes proviennent de PostgreSQL, les produits et magasins de fichiers CSV,
et les clients d'un fichier JSON. Le script `ingest.py` les contrôle et les charge
dans `retail_dw.staging`. Les scripts SQL alimentent ensuite le modèle en étoile
`warehouse` et exposent les indicateurs dans les vues `serving`. Tous les montants
sont exprimés en euros hors taxes. Les données sont synthétiques.


# RetailMarket Data Platform

> Construire un petit entrepôt de données de A à Z : des données de caisse brutes jusqu’à des indicateurs prêts pour un tableau de bord, d’abord en SQL pur, puis avec **dbt**.

Projet réalisé dans le cadre du TP1 « Construction d’un Data Warehouse » (M2 Data Engineering). Les données sont **synthétiques** et tous les montants sont en **euros HT**.

---

## Le problème

RetailMarket, une enseigne fictive de 20 magasins, veut répondre à des questions simples :

- Combien vend-on par mois, par région, par catégorie ?
- Quels produits se vendent le plus ? Quels magasins performent ?
- Quelle marge fait-on, et quel est le panier moyen ?

Les réponses sont éparpillées : les ventes sont dans la base de caisse (PostgreSQL), le catalogue et les magasins dans des CSV, les clients dans un JSON. Et on ne veut **pas** lancer de grosses requêtes d’analyse sur la base de caisse, qui doit rester rapide pour encaisser.

**La solution : un entrepôt de données séparé**, alimenté en ELT (on charge d’abord, on transforme ensuite), avec un modèle en étoile pensé pour l’analyse.

---

## Architecture

```mermaid
flowchart LR
    subgraph Sources
        A[(retail_oltp<br/>commandes, lignes)]
        B[produits.csv<br/>magasins.csv]
        C[clients.json]
    end
    A & B & C -->|Extract| I[ingest.py<br/>contrôles qualité]
    I -->|Load| S[(staging<br/>données brutes)]
    S -->|Transform SQL| W[(warehouse<br/>étoile)]
    W --> V[(serving<br/>6 vues KPI)]
```

| Zone | Contenu | À quoi ça sert |
|---|---|---|
| `staging` | Copie brute et contrôlée des 5 sources | Point d’entrée unique, rien n’est transformé |
| `warehouse` | 4 dimensions + 1 table de faits | Le modèle d’analyse |
| `serving` | 6 vues d’indicateurs | Ce que consomment un dashboard ou une API |

### Le modèle en étoile

Grain : **une ligne de commande** (le niveau le plus fin, tout le reste s’en déduit).

```mermaid
erDiagram
    DIM_DATE ||--o{ FACT_VENTES : date_key
    DIM_CLIENT ||--o{ FACT_VENTES : client_key
    DIM_PRODUIT ||--o{ FACT_VENTES : produit_key
    DIM_MAGASIN ||--o{ FACT_VENTES : magasin_key
    FACT_VENTES {
        bigint ligne_id
        bigint commande_id
        int quantite
        numeric chiffre_affaires
        numeric cout_total
        numeric marge
    }
```

Pourquoi l’étoile plutôt que le flocon ? Une seule jointure par axe d’analyse, des requêtes simples pour la BI, et une redondance négligeable (500 produits). L’étoile optimise la lecture, et un entrepôt est surtout lu.

---

## Ce que ça donne

| Indicateur | Valeur |
|---|---:|
| Chiffre d’affaires | 140 538 248 € |
| Marge | 49 970 296 € (35,56 %) |
| Commandes | 20 000 |
| Panier moyen | 7 026,91 € |
| Faits chargés | 59 722 lignes, 0 incohérence |

Le détail des réponses du TP est dans [`docs/rendu.md`](docs/rendu.md), les sorties des contrôles dans [`docs/captures/`](docs/captures/).

---

## Pourquoi passer à dbt ?

La version SQL pur marche, mais en la construisant on a touché ses limites :

| Problème rencontré en SQL pur | Ce que dbt apporte |
|---|---|
| Il faut lancer `01`, `02`, `04` dans le bon ordre, à la main | L’ordre est déduit des `ref()` entre modèles |
| Relancer `02-chargement.sql` plante (`dim_date_pkey` existe déjà) | Chaque `dbt build` reconstruit tout proprement |
| Les contrôles sont des requêtes à lancer et à lire | 53 tests automatiques, le build s’arrête au premier rouge |
| La formule de la marge est recopiée partout | Une macro `montant()` écrite une seule fois |
| La doc est un README écrit à la main | `dbt docs` génère la doc et le graphe des dépendances |

L’idée de dbt tient en une phrase : **on écrit des `SELECT`, dbt s’occupe du reste** (créer les vues et les tables, dans le bon ordre, dans le bon schéma, et tester le résultat).

```mermaid
flowchart LR
    S[(staging)] -->|source| STG[dbt_stg<br/>5 vues : typage]
    STG -->|ref| INT[dbt_int<br/>calcul des montants]
    INT -->|ref| WH[dbt_warehouse<br/>4 dims + fact_ventes]