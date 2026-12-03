"""Exécute un fichier SQL avec DuckDB et affiche le résultat de chaque requête.

Usage : uv run python scripts/run_sql.py sql/profiling/firds/01_profil_general.sql
À lancer depuis la racine du dépôt (les chemins des fichiers de données sont relatifs à la racine).
Les requêtes sont séparées par des points-virgules ; un commentaire « -- titre » juste avant une
requête sert de titre à son résultat.
"""

import sys
from pathlib import Path

import duckdb


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    sql_path = Path(sys.argv[1])
    if not sql_path.is_file():
        print(f"Fichier introuvable : {sql_path}", file=sys.stderr)
        return 1
    con = duckdb.connect()
    for block in sql_path.read_text(encoding="utf-8").split(";"):
        lines = block.strip().splitlines()
        if not any(ln.strip() and not ln.strip().startswith("--") for ln in lines):
            continue
        titles = [ln.strip()[2:].strip() for ln in lines if ln.strip().startswith("--")]
        if titles:
            print(f"\n== {titles[-1]}")
        con.sql(block).show(max_width=200, max_rows=40)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
