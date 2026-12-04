"""Vérifie la clé de contrôle des ISIN et des LEI d'un Parquet FIRDS.

ISIN : validation de `refdata.identifiers` (détail des échecs et des écarts de forme).
LEI : contrôle local (longueur, caractères, clé modulo 97) ; à déplacer dans `src/refdata/`
si un module LEI y est ajouté plus tard.

Usage : uv run python scripts/check_identifiers.py data/samples/firds/FICHIER.parquet
"""

import sys
from collections import Counter

import duckdb

from refdata.identifiers import validate_isin

ISIN_COL = "FinInstrmGnlAttrbts_Id"
LEI_COL = "Issr"
EXEMPLES = 10


def lei_ok(lei: str) -> bool:
    """LEI : lettres -> nombres (A=10..Z=35), le tout modulo 97 doit valoir 1."""
    if len(lei) != 20 or not lei.isalnum():
        return False
    return int("".join(str(int(c, 36)) for c in lei)) % 97 == 1


def distinct_values(con: duckdb.DuckDBPyConnection, path: str, col: str) -> list[str]:
    rows = con.execute(
        f"SELECT DISTINCT {col} FROM read_parquet(?) WHERE {col} IS NOT NULL", [path]
    ).fetchall()
    return [r[0] for r in rows]


def check_isin(values: list[str]) -> None:
    failures: Counter[str] = Counter()
    warnings: Counter[str] = Counter()
    invalid: list[str] = []
    for value in values:
        result = validate_isin(value)
        warnings.update(w.value for w in result.warnings)
        if not result.valid:
            failures.update(f.value for f in result.failures)
            invalid.append(value)
    print(f"ISIN : {len(values)} valeurs distinctes, {len(invalid)} invalides")
    for name, n in failures.most_common():
        print(f"  échec {name} : {n}")
    for name, n in warnings.most_common():
        print(f"  écart de forme {name} : {n} (la donnée source n'est pas normalisée)")
    for value in invalid[:EXEMPLES]:
        print(f"  exemple invalide : {value!r}")


def check_lei(values: list[str]) -> None:
    invalid = [v for v in values if not lei_ok(v)]
    print(f"LEI : {len(values)} valeurs distinctes, {len(invalid)} invalides")
    for value in invalid[:EXEMPLES]:
        print(f"  exemple invalide : {value!r}")


def main() -> int:
    if not sys.argv[1:]:
        print(__doc__)
        return 1
    con = duckdb.connect()
    path = sys.argv[1]
    check_isin(distinct_values(con, path, ISIN_COL))
    check_lei(distinct_values(con, path, LEI_COL))
    return 0


if __name__ == "__main__":
    sys.exit(main())
