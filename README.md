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

## Lancer le projet

Prérequis : Docker avec Compose et Python 3 avec `venv`. Exécuter les commandes
depuis la racine du dépôt. Sous Windows, remplacer l'activation par
`.venv\Scripts\Activate.ps1` dans PowerShell.

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt

docker compose up -d --wait
python generate.py
docker compose exec -T postgres psql -X -U admin -d retail_dw -v ON_ERROR_STOP=1 < sql/01-schema.sql
python ingest.py
docker compose exec -T postgres psql -X -U admin -d retail_dw -v ON_ERROR_STOP=1 < sql/02-chargement.sql
docker compose exec -T postgres psql -X -U admin -d retail_dw -v ON_ERROR_STOP=1 < sql/03-analyses.sql
docker compose exec -T postgres psql -X -U admin -d retail_dw -v ON_ERROR_STOP=1 < sql/04-serving.sql
docker compose exec -T postgres psql -X -U admin -d retail_dw -v ON_ERROR_STOP=1 < sql/05-controles.sql
```

Ce parcours initialise **une base vide**. `generate.py` recrée les tables de
commandes de `retail_oltp` ; les scripts de création et de chargement ne sont pas
idempotents et échouent s'ils sont relancés sur une base déjà initialisée. Les
analyses, les vues `04-serving.sql` et les contrôles peuvent être relancés.

PostgreSQL écoute uniquement sur `127.0.0.1:5432` par défaut. Si ce port est
occupé, définir `export RETAIL_POSTGRES_PORT=55432` avant de lancer Docker et les
scripts Python ; une valeur libre différente peut également être choisie. Les
identifiants `admin` / `admin123` sont destinés uniquement à ce TP local.

Pour arrêter PostgreSQL en conservant le volume et les données pour la suite :

```bash
docker compose stop
```

Le [compte rendu](docs/rendu.md) présente le modèle, les réponses et les
résultats. Les sorties de contrôle sont dans [docs/captures](docs/captures/).

## Bonus : modèles dbt

Après avoir terminé le parcours SQL et pendant que PostgreSQL fonctionne, installer
les dépendances optionnelles dans l'environnement Python, puis exécuter :

```bash
python -m pip install -r requirements-dbt.txt
cd retail_dbt
dbt debug --profiles-dir .
dbt build --profiles-dir .
dbt docs generate --profiles-dir .
dbt docs serve --profiles-dir .
```

La dernière commande démarre le site local de documentation dbt, où le graphe
de dépendances est consultable ; l'arrêter avec `Ctrl+C`. `dbt build` crée les
schémas `dbt_stg`, `dbt_int`, `dbt_warehouse` et `dbt_serving`, sans écraser
les schémas SQL initiaux. Il teste les sources, les dimensions, les faits et la
correspondance des six vues avec la couche `serving` du parcours SQL. Relancer
`docker compose up -d --wait` depuis la racine si PostgreSQL a été arrêté.

Le profil du TP reprend les identifiants locaux ci-dessus et respecte
`RETAIL_POSTGRES_PORT` ; `RETAIL_POSTGRES_HOST`, `RETAIL_POSTGRES_USER` et
`RETAIL_POSTGRES_PASSWORD` permettent aussi de les modifier. Les clés des
dimensions dbt sont des empreintes déterministes des clés métier, distinctes
des clés `IDENTITY` de l'entrepôt SQL : les deux modèles doivent être utilisés
séparément.

La dimension Date dbt est enrichie par un seed de jours fériés nationaux
métropolitains pour 2025 et 2026, d'après le
[calendrier API gouvernemental 2025](https://calendrier.api.gouv.fr/jours-feries/metropole/2025.json)
et [Service Public pour 2026](https://www.service-public.gouv.fr/particuliers/actualites/A18558?lang=fr).
Le seed ne couvre pas les éventuelles fêtes locales et doit être complété pour
d'autres années.
