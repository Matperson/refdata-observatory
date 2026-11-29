# Contribuer

Ce dépôt est développé par une seule personne, mais il suit un flux de
travail de projet d'équipe : tout passe par une pull request vérifiée par la
CI.

## Mise en route

Les prérequis (Podman, uv, just, version de Python) sont décrits dans
[`docs/environment.md`](docs/environment.md).

```bash
uv sync --locked
uv run pre-commit install --hook-type pre-commit --hook-type commit-msg
just db-up
just check
```

Le second type de hook (`commit-msg`) est nécessaire : sans lui, le format des
messages de commit n'est pas contrôlé.

## Flux de travail

1. Partir de `main` à jour :
   `git switch main && git pull --ff-only`.
2. Créer une branche `task/<sujet>` : `git switch -c task/<sujet>`.
3. Commiter par petites étapes, avec des messages au format Conventional
   Commits (voir ci-dessous).
4. Pousser la branche et ouvrir une pull request vers `main`.
5. Attendre que les contrôles `quality` et `integration` soient verts.
6. Fusionner en **squash** : c'est le seul mode autorisé, l'historique de
   `main` reste linéaire.
7. Nettoyer en local :

```bash
git switch main
git pull --ff-only
git branch -D task/<sujet>
git fetch --prune
```

`main` est protégée : pas de commit direct, pas de force push. Un hook
local refuse aussi les commits sur `main`.

## Messages de commit

Format : `type: description à l'impératif, en minuscules`.

| Type | Usage |
|---|---|
| `feat` | nouvelle fonctionnalité |
| `fix` | correction de bug |
| `docs` | documentation uniquement |
| `test` | ajout ou modification de tests |
| `refactor` | réécriture sans changement de comportement |
| `chore` | outillage, configuration, nettoyage |
| `ci` | workflows GitHub Actions |
| `build` | dépendances, packaging |

Exemple : `feat: add isin validation`.

## Avant d'ouvrir une pull request

```bash
just check
```

Cette commande lance le lint et le format (ruff), le lint SQL (sqlfluff), le
typage (pyright strict) et les tests unitaires. Les tests d'intégration
demandent la base PostgreSQL :

```bash
just db-up
just test-int
```

La CI exécute les mêmes contrôles : une PR qui passe `just check` et
`just test-int` en local doit passer en CI.

## Tests

- Un comportement nouveau s'accompagne de tests, écrits avant le code quand
  c'est possible (cycle rouge, vert, refactor).
- `unit` : tests sans dépendance externe. `integration` : tests qui utilisent
  PostgreSQL. Les marqueurs sont obligatoires (`--strict-markers`).
- Les tests comparent les résultats attendus de façon exacte (ensembles de
  raisons, valeurs normalisées), pas seulement « valide ou non ».

## Secrets et données

- Ne jamais commiter `.env`, mot de passe, jeton ou clé : gitleaks s'exécute à
  chaque commit.
- La CI n'utilise que des valeurs factices.
- Seules des données publiques sont utilisées dans ce projet.

## Décisions et documentation

- Les choix structurants sont consignés dans [`docs/adr/`](docs/adr/).
- Le raisonnement de conception est tenu dans [`docs/journal.md`](docs/journal.md).
- Toute PR qui change un comportement documenté met la documentation à jour
  dans la même PR.
