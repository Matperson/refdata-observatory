"""Convertit un ZIP FIRDS (XML) en fichier Parquet, pour échantillonner et profiler avec DuckDB.

Outil d'échantillonnage : il ne gère ni l'ingestion idempotente, ni le suivi des mises à jour,
ni les fichiers delta (DLTINS) dont la structure diffère.

Usage :
    uv run python scripts/firds_xml_to_parquet.py data/samples/firds/FULINS_C_20261128_01of01.zip
    uv run python scripts/firds_xml_to_parquet.py FICHIER.zip --limit 5000 --out SORTIE.parquet

Principe : lecture en flux (xml.etree.ElementTree.iterparse) pour ne jamais charger tout le XML en
mémoire ; un enregistrement par ligne dans un fichier JSON temporaire ; DuckDB convertit ensuite
ce fichier en Parquet. Les noms de colonnes sont les chemins des balises, séparés par « _ »
(exemple : FinInstrmGnlAttrbts_Id).
"""

import argparse
import json
import sys
import tempfile
import zipfile
from pathlib import Path
from xml.etree import ElementTree as ET

import duckdb

DEFAULT_RECORD_TAG = "RefData"


def local_name(tag: str) -> str:
    """Retire l'espace de noms XML : '{urn:...}RefData' devient 'RefData'."""
    return tag.rsplit("}", 1)[-1]


def flatten(record: ET.Element) -> dict:
    """Aplatit un enregistrement : chemin des balises (séparé par '_') vers texte.

    Une balise répétée dans un même enregistrement voit ses valeurs jointes par « | ».
    """
    out: dict[str, str] = {}

    def walk(node: ET.Element, path: list[str]) -> None:
        children = list(node)
        text = (node.text or "").strip()
        if not children and text:
            key = "_".join(path)
            out[key] = f"{out[key]}|{text}" if key in out else text
        for child in children:
            walk(child, path + [local_name(child.tag)])

    for child in record:
        walk(child, [local_name(child.tag)])
    return out


def stream_records(zip_path: Path, record_tag: str, limit: int | None):
    with zipfile.ZipFile(zip_path) as zf:
        xml_names = [n for n in zf.namelist() if n.lower().endswith(".xml")]
        if not xml_names:
            raise SystemExit(f"Aucun fichier .xml dans {zip_path}")
        with zf.open(xml_names[0]) as fh:
            count = 0
            for _, elem in ET.iterparse(fh, events=("end",)):
                if local_name(elem.tag) == record_tag:
                    yield flatten(elem)
                    elem.clear()
                    count += 1
                    if limit and count >= limit:
                        return


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("zip_path", type=Path)
    parser.add_argument(
        "--out", type=Path, help="fichier Parquet de sortie (défaut : à côté du ZIP)"
    )
    parser.add_argument(
        "--record-tag", default=DEFAULT_RECORD_TAG, help="balise d'un enregistrement"
    )
    parser.add_argument(
        "--limit", type=int, help="nombre maximal d'enregistrements (défaut : tous)"
    )
    args = parser.parse_args()

    out = args.out or args.zip_path.with_suffix(".parquet")
    out.parent.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory() as tmp:
        ndjson = Path(tmp) / "records.ndjson"
        n = 0
        with ndjson.open("w", encoding="utf-8") as fh:
            for rec in stream_records(args.zip_path, args.record_tag, args.limit):
                fh.write(json.dumps(rec, ensure_ascii=False) + "\n")
                n += 1
        if n == 0:
            print(
                f"Aucun enregistrement <{args.record_tag}> trouvé : vérifie --record-tag.",
                file=sys.stderr,
            )
            return 1
        con = duckdb.connect()
        con.execute(
            "COPY (SELECT * FROM read_json_auto("
            "?, format='nd', union_by_name=true, sample_size=-1)) TO ? (FORMAT PARQUET)",
            [str(ndjson), str(out)],
        )
        cols = con.execute("SELECT * FROM read_parquet(?) LIMIT 0", [str(out)]).description
    print(
        f"{n} enregistrements, {len(cols)} colonnes -> {out} ({out.stat().st_size / 1024:.0f} Ko)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
