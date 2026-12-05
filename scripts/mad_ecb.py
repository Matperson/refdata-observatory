"""Détection de ruptures sur les taux de change BCE : z-score classique contre MAD.

Pour chaque devise, on calcule la variation journalière logarithmique
``ln(taux_j / taux_j-1)`` entre deux jours consécutifs publiés, puis on compte les
variations atypiques selon deux méthodes :

- z-score classique : ``|z| > 3`` (convention usuelle) ;
- z-score modifié (MAD) : ``|z_modifié| > 3,5`` (Iglewicz et Hoaglin).

Les devises dont la MAD est nulle (plus de la moitié des variations sont nulles, par
exemple une devise arrimée à l'euro) sont listées à part : aucun score honnête n'existe.

Usage :
    uv run python scripts/mad_ecb.py
    uv run python scripts/mad_ecb.py --file data/samples/ecb/csv_long.parquet --top 10
"""

import argparse
from statistics import mean, stdev

import duckdb

from refdata.robust_stats import DEFAULT_THRESHOLD, mad, outlier_indices

CLASSIC_THRESHOLD = 3.0


def load_variations(path: str) -> dict[str, list[tuple[str, float]]]:
    rows = (
        duckdb.connect()
        .execute(f"""
        WITH taux AS (
            SELECT currency,
                   CAST(date AS DATE) AS jour,
                   TRY_CAST(rate_raw AS DOUBLE) AS taux
            FROM read_parquet('{path}')
        ),
        valides AS (SELECT * FROM taux WHERE taux IS NOT NULL AND taux > 0)
        SELECT currency, strftime(jour, '%Y-%m-%d') AS jour,
               ln(taux / lag(taux) OVER (PARTITION BY currency ORDER BY jour)) AS variation
        FROM valides
        QUALIFY variation IS NOT NULL
        ORDER BY currency, jour
    """)
        .fetchall()
    )
    result: dict[str, list[tuple[str, float]]] = {}
    for currency, jour, variation in rows:
        result.setdefault(currency, []).append((jour, variation))
    return result


def classic_outliers(values: list[float]) -> list[int]:
    centre, spread = mean(values), stdev(values)
    return [i for i, v in enumerate(values) if abs((v - centre) / spread) > CLASSIC_THRESHOLD]


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--file", default="data/samples/ecb/csv_long.parquet")
    parser.add_argument("--top", type=int, default=10)
    args = parser.parse_args()

    by_currency = load_variations(args.file)
    table: list[tuple[str, int, int, int, int]] = []
    skipped: list[str] = []
    for currency, series in sorted(by_currency.items()):
        values = [v for _, v in series]
        if len(values) < 3 or mad(values) == 0:
            skipped.append(f"{currency} ({len(values)} variations)")
            continue
        classic = set(classic_outliers(values))
        robust = set(outlier_indices(values, DEFAULT_THRESHOLD))
        table.append((currency, len(values), len(classic), len(robust), len(classic & robust)))

    table.sort(key=lambda row: row[3], reverse=True)
    print(f"Seuils : classique |z| > {CLASSIC_THRESHOLD}, MAD |z modifié| > {DEFAULT_THRESHOLD}\n")
    print("| Devise | Variations | Atypiques (classique) | Atypiques (MAD) | Communs |")
    print("|---|---|---|---|---|")
    for currency, n, c, r, both in table[: args.top]:
        print(f"| {currency} | {n} | {c} | {r} | {both} |")
    total_c = sum(row[2] for row in table)
    total_r = sum(row[3] for row in table)
    print(f"\nTotal sur {len(table)} devises : classique {total_c}, MAD {total_r}")
    print(f"Devises sans score (MAD nulle ou moins de 3 variations) : {len(skipped)}")
    for item in skipped:
        print(f"- {item}")


if __name__ == "__main__":
    main()
