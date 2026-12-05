"""Vérifie les ISIN, les LEI et les FIGI d'un Parquet.

Les trois contrôles viennent de `refdata.identifiers` (détail des échecs et des écarts de forme).

Usage :
    uv run python scripts/check_identifiers.py data/samples/firds/FICHIER.parquet
    uv run python scripts/check_identifiers.py data/samples/gleif/lei2.parquet \
        --no-isin --lei-col LEI
    uv run python scripts/check_identifiers.py data/samples/gleif/lei2.parquet \
        --no-isin --lei-col LEI \
        --where "Registration_RegistrationStatus NOT IN ('ANNULLED', 'DUPLICATE')"

    uv run python scripts/check_identifiers.py data/samples/openfigi/mapping.parquet \
        --no-isin --no-lei --figi-col figi

Par défaut, les colonnes sont celles de FIRDS (ISIN : FinInstrmGnlAttrbts_Id, LEI : Issr).
"""

import argparse
import sys
from collections import Counter
from collections.abc import Callable
from typing import Any

import duckdb

from refdata.identifiers import validate_figi, validate_isin, validate_lei

DEFAULT_ISIN_COL = "FinInstrmGnlAttrbts_Id"
DEFAULT_LEI_COL = "Issr"
EXEMPLES = 10


def distinct_values(
    con: duckdb.DuckDBPyConnection, path: str, col: str, where: str | None = None
) -> list[str]:
    condition = f" AND ({where})" if where else ""
    rows = con.execute(
        f'SELECT DISTINCT "{col}" FROM read_parquet(?) WHERE "{col}" IS NOT NULL{condition}',
        [path],
    ).fetchall()
    return [r[0] for r in rows]


def _check(label: str, values: list[str], validate: Callable[[str], Any]) -> None:
    failures: Counter[str] = Counter()
    warnings: Counter[str] = Counter()
    invalid: list[str] = []
    for value in values:
        result = validate(value)
        warnings.update(w.value for w in result.warnings)
        if not result.valid:
            failures.update(f.value for f in result.failures)
            invalid.append(value)
    print(f"{label} : {len(values)} valeurs distinctes, {len(invalid)} invalides")
    for name, n in failures.most_common():
        print(f"  échec {name} : {n}")
    for name, n in warnings.most_common():
        print(f"  écart de forme {name} : {n} (la donnée source n'est pas normalisée)")
    for value in invalid[:EXEMPLES]:
        print(f"  exemple invalide : {value!r}")


def check_isin(values: list[str]) -> None:
    _check("ISIN", values, validate_isin)


def check_lei(values: list[str]) -> None:
    _check("LEI", values, validate_lei)


def check_figi(values: list[str]) -> None:
    _check("FIGI", values, validate_figi)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("parquet")
    parser.add_argument("--isin-col", default=DEFAULT_ISIN_COL)
    parser.add_argument("--lei-col", default=DEFAULT_LEI_COL)
    parser.add_argument("--figi-col", help="colonne FIGI à contrôler (pas de contrôle par défaut)")
    parser.add_argument("--no-isin", action="store_true", help="ne pas contrôler les ISIN")
    parser.add_argument("--no-lei", action="store_true", help="ne pas contrôler les LEI")
    parser.add_argument(
        "--where",
        help="condition SQL pour restreindre les lignes (outil local, ne pas exposer à des tiers)",
    )
    args = parser.parse_args()

    con = duckdb.connect()
    if not args.no_isin:
        check_isin(distinct_values(con, args.parquet, args.isin_col, args.where))
    if not args.no_lei:
        check_lei(distinct_values(con, args.parquet, args.lei_col, args.where))
    if args.figi_col:
        check_figi(distinct_values(con, args.parquet, args.figi_col, args.where))
    return 0


if __name__ == "__main__":
    sys.exit(main())
