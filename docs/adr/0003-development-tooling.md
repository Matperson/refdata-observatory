# ADR 0003 : outillage de développement

- **Statut** : accepté
- **Date** : 2026-11-29

## Contexte

Le projet est développé seul, sur Python 3.14, et sert de vitrine : la qualité
doit être vérifiable par quelqu'un qui clone le dépôt. Trois exigences :

- un environnement reproductible à l'identique (poste local et CI) ;
- des contrôles identiques en local (`just check`) et en CI,
  pour qu'une PR verte en CI l'ait déjà été sur le poste ;
- un point d'entrée unique pour les commandes courantes.

## Décisions

| Domaine | Outil | Rôle |
|---|---|---|
| Environnement et dépendances | uv 0.13 | `uv.lock` versionné, `uv sync --locked` en CI, Python épinglé par `.python-version` |
| Lint et format | ruff 0.17 | remplace un empilement flake8, isort et black |
| Typage | pyright 1.1, mode strict | erreurs de types bloquantes en CI |
| Tests | pytest 9, pytest-cov | marqueurs `unit` et `integration` ; l'intégration exige PostgreSQL |
| SQL | sqlfluff 4.5.0, dialecte PostgreSQL | lint de `transform/` |
| Hooks de commit | pre-commit | ruff, gitleaks, fichiers volumineux (500 Ko), fins de ligne, YAML/TOML, interdiction de commiter sur `main` |
| Commandes | just 1.59 | recettes `check`, `lint`, `lint-sql`, `typecheck`, `test`, `test-int`, `db-*` |
| Messages de commit | Conventional Commits | vérifiés par un hook `commit-msg` |

Les hooks ne lancent ni pyright, ni sqlfluff, ni pytest : ces contrôles sont dans `just check` et dans la CI.

## Alternatives écartées

| Domaine | Alternative | Raison du rejet |
|---|---|---|
| Dépendances | pip + venv, pip-tools, Poetry | uv gère l'environnement, la résolution, le lockfile et l'installation de Python avec un seul outil. Le résultat est reproductible sans outil supplémentaire. |
| Lint et format | flake8 + isort + black | ruff remplace les trois avec une seule configuration dans `pyproject.toml` |
| Typage | mypy | Alternative équivalente pour ce projet, sans comparaison approfondie. Pyright retenu parce que le mode strict s'active en un réglage (`typeCheckingMode`) dans `pyproject.toml` et que l'outil est déjà appliqué en CI. Choix réversible : les annotations restent valables avec mypy. |
| Commandes | Makefile | just a une syntaxe plus lisible, charge `.env` nativement (`set dotenv-load`) et évite les particularités des cibles de make. |

## Conséquences

**Positives**

- Un clone neuf se met en route avec `uv sync` et `just`.
- Les contrôles de la CI sont les mêmes que `just check`.
- Les secrets sont arrêtés avant le commit (gitleaks).
- Les commits directs sur `main` sont refusés en local, en plus de la protection GitHub.

**Négatives**

- Pyright strict impose des annotations partout, y compris dans les tests.
- uv, ruff et just sont à installer en dehors de Python.
- Les hooks rallongent chaque commit de quelques secondes.
- La version de ruff est épinglée à deux endroits (`uv.lock` et le `rev` de pre-commit) : elles doivent être mises à jour ensemble.
- La version de gitleaks est épinglée à deux endroits (le `rev` du hook pre-commit et l'image du job `secrets` de la CI) : elles doivent être mises à jour ensemble.

## Références

- ADR 0002 : intégration continue.
- `docs/environment.md`, section « Politique de versions ».
