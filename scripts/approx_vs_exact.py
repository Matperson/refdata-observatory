"""Compare calculs exacts et approchés (DuckDB) : erreur, temps, mémoire.

Chaque requête est exécutée dans un processus séparé, ``REPEATS`` fois. Le temps est
la médiane du temps d'exécution de la requête seule. La mémoire est le pic de mémoire
résidente du processus (``ru_maxrss``), moins celui d'un processus qui n'exécute que
``SELECT 1`` (le coût de Python et de DuckDB eux-mêmes).

Usage :
    uv run python scripts/approx_vs_exact.py
    uv run python scripts/approx_vs_exact.py --samples data/samples
"""

import argparse
import json
import os
import subprocess
import sys
import time
from dataclasses import dataclass
from statistics import median

import duckdb

REPEATS = 3
REFERENCE_DATE = "2026-12-05"


@dataclass(frozen=True)
class Case:
    label: str
    exact: str
    approx: str


@dataclass(frozen=True)
class Measure:
    value: float
    seconds: float
    peak_mb: float


def build_cases(samples: str) -> list[Case]:
    firds = f"read_parquet('{samples}/firds/FULINS_*.parquet', union_by_name = true)"
    lei2 = f"read_parquet('{samples}/gleif/lei2.parquet')"
    repex = f"read_parquet('{samples}/gleif/repex.parquet')"
    per_issuer = f"""(SELECT COUNT(DISTINCT FinInstrmGnlAttrbts_Id) AS n
                      FROM {firds} GROUP BY Issr)"""
    age = f"date_diff('day', CAST(Registration_LastUpdateDate AS DATE), DATE '{REFERENCE_DATE}')"
    cases = [
        Case(
            "ISIN distincts (FIRDS)",
            f"SELECT COUNT(DISTINCT FinInstrmGnlAttrbts_Id) FROM {firds}",
            f"SELECT approx_count_distinct(FinInstrmGnlAttrbts_Id) FROM {firds}",
        ),
        Case(
            "LEI distincts (lei2)",
            f"SELECT COUNT(DISTINCT LEI) FROM {lei2}",
            f"SELECT approx_count_distinct(LEI) FROM {lei2}",
        ),
        Case(
            "LEI distincts (repex)",
            f"SELECT COUNT(DISTINCT LEI) FROM {repex}",
            f"SELECT approx_count_distinct(LEI) FROM {repex}",
        ),
    ]
    for q in (0.5, 0.9, 0.99):
        cases.append(
            Case(
                f"ISIN par émetteur, quantile {q}",
                f"SELECT quantile_cont(n, {q}) FROM {per_issuer}",
                f"SELECT approx_quantile(n, {q}) FROM {per_issuer}",
            )
        )
    for q in (0.5, 0.99):
        cases.append(
            Case(
                f"Âge de l'enregistrement lei2 (jours), quantile {q}",
                f"SELECT quantile_cont({age}, {q}) FROM {lei2}",
                f"SELECT approx_quantile({age}, {q}) FROM {lei2}",
            )
        )
    return cases


def run_child(sql: str) -> None:
    con = duckdb.connect()
    start = time.perf_counter()
    value = con.execute(sql).fetchall()[0][0]
    seconds = time.perf_counter() - start
    print(json.dumps({"value": float(value), "seconds": seconds}))


def run_once(sql: str) -> tuple[float, float, float]:
    proc = subprocess.Popen(
        [sys.executable, __file__, "--child", sql],
        stdout=subprocess.PIPE,
        text=True,
    )
    assert proc.stdout is not None
    out = proc.stdout.read()
    _, status, usage = os.wait4(proc.pid, 0)
    proc.stdout.close()
    if status != 0:
        raise RuntimeError(f"child failed (status {status}) for: {sql}")
    data = json.loads(out)
    return data["value"], data["seconds"], usage.ru_maxrss / 1024  # Linux : Ko -> Mo


def measure(sql: str, baseline_mb: float) -> Measure:
    runs = [run_once(sql) for _ in range(REPEATS)]
    return Measure(
        value=runs[0][0],
        seconds=median(r[1] for r in runs),
        peak_mb=max(0.0, median(r[2] for r in runs) - baseline_mb),
    )


def relative_error(exact: float, approx: float) -> str:
    if exact == 0:
        return f"absolue {abs(approx - exact):g}"
    return f"{100 * abs(approx - exact) / abs(exact):.3f} %"


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--samples", default="data/samples")
    parser.add_argument("--child", help=argparse.SUPPRESS)
    args = parser.parse_args()
    if args.child:
        run_child(args.child)
        return

    baseline_mb = median(run_once("SELECT 1")[2] for _ in range(REPEATS))
    print(f"Base du processus (Python + DuckDB) : {baseline_mb:.0f} Mo, retirée des mesures")
    print(f"Médiane de {REPEATS} exécutions par méthode, date de référence {REFERENCE_DATE}\n")
    print(
        "| Mesure | Exact | Approché | Erreur relative "
        "| Temps exact (s) | Temps approché (s) | Mémoire exact (Mo) | Mémoire approché (Mo) |"
    )
    print("|---|---|---|---|---|---|---|---|")
    for case in build_cases(args.samples):
        exact = measure(case.exact, baseline_mb)
        approx = measure(case.approx, baseline_mb)
        print(
            f"| {case.label} | {exact.value:.10g} | {approx.value:.10g} "
            f"| {relative_error(exact.value, approx.value)} "
            f"| {exact.seconds:.3f} | {approx.seconds:.3f} "
            f"| {exact.peak_mb:.0f} | {approx.peak_mb:.0f} |"
        )


if __name__ == "__main__":
    main()
