"""Analyse ponctuelle : d'où viennent les LEI dont la clé de contrôle est invalide ?

Script d'investigation : il ne fait pas partie du pipeline. Il découpe les LEI à clé de contrôle
invalide (modulo 97 différent de 1) par préfixe, organisme gestionnaire, statut, pays et année.

Usage : uv run python scripts/analyse_lei_invalides.py data/samples/gleif/lei2.parquet
"""

import sys
from collections import Counter

import duckdb


def digits(text: str) -> str:
    return "".join(str(int(c, 36)) for c in text)


def lei_ok(lei: str) -> bool:
    return len(lei) == 20 and lei.isalnum() and int(digits(lei)) % 97 == 1


def expected_check(first18: str) -> str:
    return f"{98 - int(digits(first18) + '00') % 97:02d}"


def show(title: str, invalid: Counter, total: Counter, top: int = 8) -> None:
    print(f"\n== {title}")
    for key, n_bad in invalid.most_common(top):
        n_all = total[key]
        print(f"  {key!s:30} invalides : {n_bad:5}   sur {n_all:8}   ({100 * n_bad / n_all:.2f} %)")


def main() -> int:
    if not sys.argv[1:]:
        print(__doc__)
        return 1
    rows = (
        duckdb.connect()
        .execute(
            "SELECT LEI, Registration_ManagingLOU, Registration_RegistrationStatus,"
            " Entity_EntityStatus, Entity_LegalAddress_Country,"
            " substr(CAST(Entity_EntityCreationDate AS VARCHAR), 1, 4),"
            " substr(CAST(Registration_InitialRegistrationDate AS VARCHAR), 1, 4)"
            " FROM read_parquet(?)",
            [sys.argv[1]],
        )
        .fetchall()
    )
    labels = [
        "préfixe (4 premiers caractères)",
        "organisme gestionnaire (ManagingLOU)",
        "statut d'enregistrement",
        "statut d'entité",
        "pays",
        "année de création",
        "année de première inscription",
    ]
    getters = [
        lambda r: r[0][:4],
        lambda r: r[1],
        lambda r: r[2],
        lambda r: r[3],
        lambda r: r[4],
        lambda r: r[5],
        lambda r: r[6],
    ]
    bad = [r for r in rows if not lei_ok(r[0])]
    print(f"{len(bad)} lignes invalides sur {len(rows)}")
    for label, get in zip(labels, getters, strict=True):
        show(label, Counter(get(r) for r in bad), Counter(get(r) for r in rows))
    print("\n== Clé attendue et clé présente (10 exemples)")
    for r in bad[:10]:
        print(f"  {r[0]}  clé présente {r[0][18:]}  clé attendue {expected_check(r[0][:18])}")
    same = sum(1 for r in bad if r[0][18:] == expected_check(r[0][:18]))
    print(f"  clé présente = clé attendue : {same} (doit être 0)")
    chars = Counter(c for r in bad for c in r[0][6:18])
    print("\n== Caractères utilisés (positions 7 à 18) :", "".join(sorted(chars)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
