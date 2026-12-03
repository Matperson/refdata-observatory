# Environnement technique

Ce document décrit l'environnement de référence pour développer et exécuter refdata-observatory en local, et comment le vérifier.
Les versions de la colonne « testée » sont celles du poste de référence du projet.

Dernière mise à jour : 2026-11-18

## 1. Poste de référence

| Élément | Valeur |
|---|---|
| Système | Fedora Linux 44 (KDE Plasma Desktop Edition) |
| Conteneurs | Podman en mode rootless, sans démon |
| Fournisseur Compose | podman-compose, appelé par `podman compose` |
| Python | 3.14 (épinglé dans `.python-version`) |
| Gestionnaire Python | uv (dépendances verrouillées dans `uv.lock`) |
| Lanceur de tâches | just |

## 2. Logiciels requis

| Logiciel | Rôle | Version testée | Installation sous Fedora | Vérification |
|---|---|---|---|---|
| Git | Contrôle de version | 2.55.0 | `sudo dnf install git` | `git --version` |
| Podman | Conteneurs rootless | 5.8.4 | `sudo dnf install podman` | `podman --version` |
| podman-compose | Compose pour Podman | 1.6.0 | `sudo dnf install podman-compose` | `podman compose version` |
| uv | Python et dépendances | 0.13.8 | documentation officielle d'uv | `uv --version` |
| just | Commandes du projet | 1.59.0 | `sudo dnf install just` | `just --version` |
| Client SSH | Accès à GitHub | fourni par le système | | `ssh -T git@github.com` |

Python 3.14 est installé par uv selon `.python-version` : aucune installation système n'est nécessaire.

### Outils de développement (installés par uv)

Ces outils sont déclarés dans `pyproject.toml` (groupe de développement) et installés par `just install` : pytest, pytest-cov, ruff, pyright, pre-commit, sqlfluff.
Leurs versions exactes sont dans `uv.lock`.

### Comptes et accès

- Compte GitHub avec authentification à deux facteurs et clé SSH enregistrée.
- Aucun service payant ni compte cloud n'est requis à ce stade.

## 3. Base de données

| Composant | Version | Remarque |
|---|---|---|
| PostgreSQL | 18.7 | Image pgvector basée sur l'image officielle PostgreSQL |
| pgvector | 0.8.7 | Extension `vector` |
| Image | `docker.io/pgvector/pgvector:0.8.7-pg18` | Tag précis, jamais `latest` |
| Volume de données | monté sur `/var/lib/postgresql` | Chemin recommandé pour PostgreSQL 18 par la documentation officielle ; persistance vérifiée |

### Extensions activées

| Extension | Usage |
|---|---|
| vector | Embeddings, distances, index HNSW |
| pg_trgm | Similarité de textes, recherche floue |
| fuzzystrmatch | Distance de Levenshtein, soundex |
| unaccent | Retrait des accents avant comparaison |
| btree_gist | Contraintes d'exclusion sur périodes (historisation) |
| pg_stat_statements | Statistiques de requêtes (chargée via `shared_preload_libraries`) |

Les extensions sont créées par `infra/sql/bootstrap.sql` et vérifiées par `infra/sql/check_extensions.sql`.

### Rôles et schémas

- Rôles : `refdata_owner` (amorçage et administration), `refdata_app` (application), `refdata_ro` (lecture seule).
- Schémas : `raw`, `staging`, `core`, `marts`, `ops`.

## 4. Configuration locale

- Port publié sur la machine : `127.0.0.1:5433` (non exposé au réseau).
- Variables d'environnement : voir `.env.example` (7 variables). Le fichier `.env` n'est jamais versionné.
- Les mots de passe sont générés localement (`openssl rand -hex 24`).

## 5. Démarrage et vérification rapide

    # 1. fichier d'environnement : remplacer chaque CHANGE_ME (openssl rand -hex 24)
    cp .env.example .env
    # 2. dépendances Python
    just install
    # 3. hooks Git, une fois par clone
    uv run pre-commit install --hook-type pre-commit --hook-type commit-msg
    # 4. démarre PostgreSQL et applique l'amorçage
    just db-up
    # 5. vérifications
    just db-check    # les 6 extensions fonctionnent
    just check       # lint, typage, tests unitaires
    just test-int    # tests d'intégration (base démarrée)

## 6. Limites connues

- **Une instance par machine.** Le conteneur (`refdata-db`) et le volume (`refdata_pgdata`) ont des noms fixes :
  un second clone du dépôt réutilise la base du premier, et `just db-destroy` la supprime.

## 7. Intégration continue

La CI (Github Actions, `.github/workflows/ci.yml`) s'exécute à chaque pull request et chaque fusion dans `main`.
Décisions: [ADR 0002](adr/0002-continuous-integration.md).

| Job | Contenu |
|---|---|
| `quality` | hooks pre-commit, pyright, sqlfluff, tests unitaires avec couverture |
| `integration` | PostgreSQL 18 + pgvector (`0.8.7-pg18`), amorçage, tests d'intégration |
| `secrets` | **`secrets`** : analyse tout l'historique Git avec gitleaks (v8.30.0) et échoue si un secret est détecté. Le hook local ne contrôle que les changements indexés. |

- Python: version de `.python-version` (3.14), dépendances de `uv.lock`
- Mots de passe de la CI : factices, base éphémère. Aucun secret Github n'est utilisé.
- Reproduire en local : `just check` (qualité), puis `just db-up` et `just test-int` (intégration).
- `main` est protégée : pull request obligatoire, vérifications `quality` et `integration` exigées, fusion par squash, historique linéaire.

## 8. Politique de versions

- Les versions de l'image et de Python sont épinglées. Tout changement passe par une branche dédiée et un ADR.
- L'intégration continue (GitHub Actions) utilise Docker avec la même image que le poste local.

## Données d'échantillon

Décision : aucune donnée lourde dans Git.

- Les échantillons des sources (FIRDS, GLEIF, OpenFIGI, BCE) vivent dans `data/samples/<source>/`, dossier ignoré par `.gitignore`.
- On les retélécharge depuis la source publique ; les fichiers Parquet d'échantillonnage se régénèrent avec `scripts/firds_xml_to_parquet.py`.
- Raisons : taille des fichiers, licences différentes selon les sources, reproductibilité (le dépôt doit rester léger et clonable).
- Les requêtes de profilage, elles, sont versionnées dans `sql/profiling/<source>/`.
