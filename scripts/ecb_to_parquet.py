"""Convertit les fichiers de taux de change de référence de la BCE en trois Parquet « longs ».

Entrées (dans --dir, par défaut data/samples/ecb) :
    eurofxref-hist.zip    CSV de l'historique complet (une colonne par devise, N/A si absent)
    eurofxref-hist.xml    même historique en XML (une balise Cube par devise et par jour)
    eurofxref-daily.xml   dernier jour publié, en XML

Sorties (dans le même dossier) :
    csv_long.parquet, xml_hist_long.parquet, xml_daily_long.parquet

Les trois fichiers ont les mêmes colonnes :
    source     csv, xml_hist ou xml_daily
    date       texte tel qu'écrit dans la source
    currency   code de devise tel qu'écrit dans la source
    rate_raw   taux en texte, sans aucune conversion (N/A du CSV conservé tel quel)
    jour_n     rang du jour dans le fichier (1 = premier jour rencontré)

Le taux reste du texte pour que le profilage voie les valeurs exactes de la source. Aucune valeur
n'est recalculée ni corrigée : la politique de réutilisation de la BCE impose de ne pas modifier
les statistiques.

Usage :
    uv run python scripts/ecb_to_parquet.py
    uv run python scripts/ecb_to_parquet.py --dir /tmp/essai_ecb
"""

import argparse
import json
import sys
import xml.etree.ElementTree as ET
import zipfile
from pathlib import Path

import duckdb

DEFAULT_DIR = "data/samples/ecb"
CSV_NAME = "eurofxref-hist.csv"


def extract_csv(zip_path: Path, target: Path) -> None:
    with zipfile.ZipFile(zip_path) as archive:
        names = [n for n in archive.namelist() if n.endswith(".csv")]
        if len(names) != 1:
            raise SystemExit(f"{zip_path} doit contenir exactement un CSV, trouvé : {names}")
        target.write_bytes(archive.read(names[0]))


def csv_to_parquet(csv_path: Path, out: Path) -> int:
    """Une ligne par (date, devise). Les colonnes de devise sont celles dont le nom a 3 lettres."""
    con = duckdb.connect()
    con.execute(
        "CREATE TEMP TABLE brut AS SELECT row_number() OVER () AS jour_n, * "
        "FROM read_csv(?, header = true, all_varchar = true)",
        [str(csv_path)],
    )
    columns = [r[0] for r in con.execute("DESCRIBE brut").fetchall()]
    currencies = [c for c in columns if len(c) == 3 and c.isalpha() and c.isupper()]
    ignored = [c for c in columns if c not in currencies and c not in ("jour_n", "Date")]
    if "Date" not in columns:
        raise SystemExit(f"Colonne Date absente de {csv_path} : {columns[:5]}")
    if ignored:
        print(f"  colonnes ignorées (pas un code de devise) : {ignored}")
    selects = " UNION ALL ".join(
        f"SELECT 'csv' AS source, \"Date\" AS date, '{c}' AS currency, \"{c}\" AS rate_raw, jour_n "
        f"FROM brut"
        for c in currencies
    )
    con.execute(f"COPY ({selects}) TO ? (FORMAT PARQUET)", [str(out)])
    return con.execute("SELECT COUNT(*) FROM read_parquet(?)", [str(out)]).fetchall()[0][0]


def xml_rows(path: Path, source: str):
    """Lit le XML en flux : un Cube avec `time` ouvre un jour, un avec `currency` est un taux."""
    day = None
    day_n = 0
    for event, element in ET.iterparse(path, events=("start", "end")):
        tag = element.tag.rsplit("}", 1)[-1]
        if tag != "Cube":
            continue
        if event == "start" and "time" in element.attrib:
            day = element.attrib["time"]
            day_n += 1
        elif event == "end" and "currency" in element.attrib:
            yield {
                "source": source,
                "date": day,
                "currency": element.attrib["currency"],
                "rate_raw": element.attrib.get("rate"),
                "jour_n": day_n,
            }
            element.clear()


def xml_to_parquet(xml_path: Path, out: Path, source: str) -> int:
    temp = out.with_suffix(".tmp.jsonl")
    with temp.open("w", encoding="utf-8") as handle:
        for row in xml_rows(xml_path, source):
            handle.write(json.dumps(row) + "\n")
    columns = (
        "{'source': 'VARCHAR', 'date': 'VARCHAR', 'currency': 'VARCHAR', "
        "'rate_raw': 'VARCHAR', 'jour_n': 'BIGINT'}"
    )
    con = duckdb.connect()
    con.execute(
        f"COPY (SELECT * FROM read_json(?, format = 'nd', columns = {columns})) "
        f"TO ? (FORMAT PARQUET)",
        [str(temp), str(out)],
    )
    temp.unlink()
    return con.execute("SELECT COUNT(*) FROM read_parquet(?)", [str(out)]).fetchall()[0][0]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--dir", default=DEFAULT_DIR)
    args = parser.parse_args()
    folder = Path(args.dir)

    zip_path = folder / "eurofxref-hist.zip"
    csv_path = folder / CSV_NAME
    if zip_path.exists():
        extract_csv(zip_path, csv_path)
    if not csv_path.exists():
        print(f"Ni {zip_path} ni {csv_path} : télécharger d'abord les fichiers", file=sys.stderr)
        return 1

    n = csv_to_parquet(csv_path, folder / "csv_long.parquet")
    print(f"csv_long.parquet : {n} lignes")
    for name, source in (("eurofxref-hist.xml", "xml_hist"), ("eurofxref-daily.xml", "xml_daily")):
        xml_path = folder / name
        if not xml_path.exists():
            print(f"{xml_path} absent : ignoré", file=sys.stderr)
            continue
        n = xml_to_parquet(xml_path, folder / f"{source}_long.parquet", source)
        print(f"{source}_long.parquet : {n} lignes")
    return 0


if __name__ == "__main__":
    sys.exit(main())
