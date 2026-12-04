"""Vérifie les ISIN, les LEI et les FIGI d'un Parquet.

ISIN : validation de `refdata.identifiers` (détail des échecs et des écarts de forme).
LEI : contrôle local (longueur, caractères, clé modulo 97) ; à déplacer dans `src/refdata/`
si un module LEI y est ajouté plus tard.
FIGI : contrôle local (12 caractères, 3e caractère G, pas de voyelle en positions 4 à 11, clé
« Modulus 10 Double Add Double » ; règles de la FAQ OpenFIGI), à déplacer de la même façon.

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

import duckdb

from refdata.identifiers import validate_isin

DEFAULT_ISIN_COL = "FinInstrmGnlAttrbts_Id"
DEFAULT_LEI_COL = "Issr"
EXEMPLES = 10
VOWELS = set("AEIOU")


def lei_ok(lei: str) -> bool:
    """LEI : 20 caractères A-Z/0-9, lettres -> nombres (A=10..Z=35), le tout modulo 97 == 1."""
    if len(lei) != 20 or not lei.isascii() or not lei.isalnum() or lei != lei.upper():
        return False
    return int("".join(str(int(c, 36)) for c in lei)) % 97 == 1


def figi_failure(figi: str) -> str | None:
    """Renvoie la raison de l'échec d'un FIGI, ou None s'il est valide."""
    if len(figi) != 12:
        return "longueur"
    if not figi.isascii() or not figi.isalnum() or figi != figi.upper():
        return "caractères"
    if figi[2] != "G":
        return "troisième caractère"
    if any(c in VOWELS for c in figi[3:11]):
        return "voyelle"
    if not figi[11].isdigit():
        return "clé non numérique"
    total = 0
    for position, char in enumerate(reversed(figi[:11]), start=1):
        value = int(char, 36)  # A = 10, B = 11, ...
        if position % 2 == 0:
            value *= 2
        total += sum(int(d) for d in str(value))
    expected = (10 - total % 10) % 10
    return None if expected == int(figi[11]) else "clé de contrôle"


def distinct_values(
    con: duckdb.DuckDBPyConnection, path: str, col: str, where: str | None = None
) -> list[str]:
    condition = f" AND ({where})" if where else ""
    rows = con.execute(
        f'SELECT DISTINCT "{col}" FROM read_parquet(?) WHERE "{col}" IS NOT NULL{condition}',
        [path],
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


def check_figi(values: list[str]) -> None:
    failures = Counter(r for v in values if (r := figi_failure(v)))
    print(f"FIGI : {len(values)} valeurs distinctes, {sum(failures.values())} invalides")
    for name, n in failures.most_common():
        print(f"  échec {name} : {n}")
    shown = [v for v in values if figi_failure(v)][:EXEMPLES]
    for value in shown:
        print(f"  exemple invalide : {value!r}")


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
