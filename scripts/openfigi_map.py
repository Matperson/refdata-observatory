"""Interroge l'API de correspondance OpenFIGI pour un échantillon d'ISIN et écrit un Parquet.

OpenFIGI ne publie pas de fichier complet : on construit l'échantillon à partir des ISIN d'un
Parquet FIRDS, on les envoie à l'API (POST /v3/mapping) et on garde les réponses.

Sorties (à côté du fichier --out) :
    mapping.raw.jsonl   une ligne par ISIN interrogé (réponse brute), sert à la reprise
    mapping.flat.jsonl  une ligne par couple (ISIN, FIGI), ou une ligne sans FIGI si l'API
                        répond « warning » ou « error » pour cet ISIN (régénéré à chaque exécution)
    mapping.parquet     le fichier à profiler

Usage :
    export OPENFIGI_API_KEY=...        (facultatif : sans clé, les limites sont plus basses)
    uv run python scripts/openfigi_map.py --sample-size 2000
    uv run python scripts/openfigi_map.py --sample-size 200 --seed 7 --out /tmp/essai.parquet

Relancer la même commande reprend là où le script s'est arrêté (les ISIN déjà présents dans
mapping.raw.jsonl ne sont pas redemandés). Changer --seed ou --sample-size change l'échantillon :
supprimer alors mapping.raw.jsonl pour repartir de zéro.

Règles de politesse envers l'API (source : documentation OpenFIGI) :
- sans clé : 10 jobs par requête, 25 requêtes par minute ; avec clé : 100 jobs, 250 par minute ;
- sur HTTP 429, attendre le nombre de secondes de l'en-tête retry-after ;
- sur 500 et 503, recommencer avec une attente croissante.
La clé est lue dans la variable d'environnement OPENFIGI_API_KEY, ou à défaut dans le fichier
.env du dossier courant (ligne OPENFIGI_API_KEY=...). Elle n'est jamais affichée ni copiée
dans un fichier de sortie.
"""

import argparse
import json
import os
import sys
import time
import urllib.error
import urllib.request
from datetime import UTC, datetime
from pathlib import Path

import duckdb

DEFAULT_ISIN_GLOB = "data/samples/firds/FULINS_*.parquet"
DEFAULT_ISIN_COL = "FinInstrmGnlAttrbts_Id"
DEFAULT_URL = "https://api.openfigi.com/v3/mapping"
DEFAULT_OUT = "data/samples/openfigi/mapping.parquet"

# (jobs par requête, secondes entre deux requêtes) ; l'intervalle laisse une petite marge
# sous les limites publiées : 25 par minute = 2,4 s ; 250 par minute = 0,24 s.
LIMITS_NO_KEY = (10, 2.6)
LIMITS_WITH_KEY = (100, 0.3)

MAX_RETRIES = 5
DATA_FIELDS = [
    "figi",
    "securityType",
    "marketSector",
    "exchCode",
    "securityType2",
    "ticker",
    "name",
    "shareClassFIGI",
    "compositeFIGI",
    "securityDescription",
    "metadata",
]
FATAL_STATUS = {400, 401, 404, 405, 406, 413, 415}


def load_api_key(env_file: Path) -> str | None:
    """Clé d'API : variable d'environnement d'abord, puis ligne OPENFIGI_API_KEY du fichier .env."""
    key = os.environ.get("OPENFIGI_API_KEY")
    if key:
        return key
    if not env_file.is_file():
        return None
    for line in env_file.read_text(encoding="utf-8").splitlines():
        name, separator, value = line.strip().partition("=")
        if separator and name.strip() == "OPENFIGI_API_KEY":
            return value.strip().strip("\"'") or None
    return None


class ApiError(Exception):
    """Erreur qui ne se règle pas en réessayant : le script s'arrête, la reprise reste possible."""


def sample_isins(
    isin_glob: str, isin_col: str, size: int, seed: int, where: str | None
) -> list[str]:
    """Tirage déterministe : même seed et mêmes fichiers donnent les mêmes ISIN."""
    condition = f" AND ({where})" if where else ""
    rows = (
        duckdb.connect()
        .execute(
            f'SELECT DISTINCT "{isin_col}" AS isin '
            f"FROM read_parquet(?, union_by_name=true) "
            f'WHERE "{isin_col}" IS NOT NULL{condition} '
            f"ORDER BY hash(CAST(? AS VARCHAR) || isin), isin LIMIT ?",
            [isin_glob, seed, size],
        )
        .fetchall()
    )
    return [r[0] for r in rows]


def already_done(raw_path: Path) -> set[str]:
    if not raw_path.exists():
        return set()
    done = set()
    with raw_path.open(encoding="utf-8") as handle:
        for line in handle:
            if line.strip():
                done.add(json.loads(line)["isin"])
    return done


def post_batch(url: str, api_key: str | None, isins: list[str]) -> list[dict]:
    """Envoie un lot ; renvoie la liste des résultats, dans l'ordre des ISIN envoyés."""
    body = json.dumps([{"idType": "ID_ISIN", "idValue": isin} for isin in isins]).encode()
    headers = {"Content-Type": "application/json"}
    if api_key:
        headers["X-OPENFIGI-APIKEY"] = api_key
    for attempt in range(MAX_RETRIES + 1):
        request = urllib.request.Request(url, data=body, headers=headers, method="POST")
        wait = 0.0
        try:
            with urllib.request.urlopen(request, timeout=60) as response:
                results = json.loads(response.read().decode("utf-8"))
            if not isinstance(results, list) or len(results) != len(isins):
                raise ApiError(
                    "réponse inattendue : le nombre de résultats diffère du nombre de jobs"
                )
            return results
        except urllib.error.HTTPError as error:
            if error.code == 429:
                retry_after = error.headers.get("retry-after")
                wait = float(retry_after) if retry_after and retry_after.isdigit() else 60.0
                print(f"  429 : attente de {wait:.0f} s", file=sys.stderr)
            elif error.code in (500, 503):
                wait = 2.0 ** (attempt + 1)
                print(f"  {error.code} : nouvel essai dans {wait:.0f} s", file=sys.stderr)
            elif error.code in FATAL_STATUS:
                raise ApiError(
                    f"HTTP {error.code} : arrêt (voir la documentation OpenFIGI)"
                ) from error
            else:
                raise ApiError(f"HTTP {error.code} inattendu : arrêt") from error
        except (urllib.error.URLError, TimeoutError) as error:
            wait = 2.0 ** (attempt + 1)
            print(f"  réseau ({error}) : nouvel essai dans {wait:.0f} s", file=sys.stderr)
        if attempt == MAX_RETRIES:
            raise ApiError("trop d'échecs successifs : arrêt, relancer pour reprendre")
        time.sleep(wait)
    raise ApiError("inatteignable")  # pour le typage


def classify(result: dict) -> tuple[str, str | None, list[dict]]:
    """Renvoie (genre, message, instruments). Genre : data, warning ou error."""
    if "data" in result:
        return "data", None, result["data"] or []
    if "warning" in result:
        return "warning", str(result["warning"]), []
    if "error" in result:
        return "error", str(result["error"]), []
    return "error", "réponse sans data, warning ni error", []


def write_flat(raw_path: Path, flat_path: Path, keep: set[str]) -> int:
    n = 0
    with raw_path.open(encoding="utf-8") as src, flat_path.open("w", encoding="utf-8") as dst:
        for line in src:
            if not line.strip():
                continue
            raw = json.loads(line)
            if raw["isin"] not in keep:
                continue
            base = {
                "isin": raw["isin"],
                "kind": raw["kind"],
                "message": raw["message"],
                "requested_at": raw["requested_at"],
            }
            instruments = raw["data"] or [{}]
            for instrument in instruments:
                row = dict(base)
                for field in DATA_FIELDS:
                    value = instrument.get(field)
                    row[field] = None if value is None else str(value)
                dst.write(json.dumps(row, ensure_ascii=False) + "\n")
                n += 1
    return n


def to_parquet(flat_path: Path, out: Path) -> None:
    columns = {
        "isin": "VARCHAR",
        "kind": "VARCHAR",
        "message": "VARCHAR",
        "requested_at": "VARCHAR",
    }
    columns.update({field: "VARCHAR" for field in DATA_FIELDS})
    spec = ", ".join(f"'{name}': '{kind}'" for name, kind in columns.items())
    duckdb.connect().execute(
        f"COPY (SELECT * FROM read_json(?, format='nd', columns={{{spec}}}) "
        f"ORDER BY isin, figi) TO ? (FORMAT PARQUET)",
        [str(flat_path), str(out)],
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument(
        "--isins-from", default=DEFAULT_ISIN_GLOB, help="Parquet FIRDS (motif accepté)"
    )
    parser.add_argument("--isin-col", default=DEFAULT_ISIN_COL)
    parser.add_argument("--where", help="condition SQL pour restreindre les ISIN tirés")
    parser.add_argument("--sample-size", type=int, default=2000)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--out", default=DEFAULT_OUT)
    parser.add_argument("--api-url", default=DEFAULT_URL)
    parser.add_argument("--env-file", default=".env", help="fichier où chercher OPENFIGI_API_KEY")
    args = parser.parse_args()

    api_key = load_api_key(Path(args.env_file))
    batch_size, interval = LIMITS_WITH_KEY if api_key else LIMITS_NO_KEY
    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    raw_path = out.with_suffix(".raw.jsonl")
    flat_path = out.with_suffix(".flat.jsonl")

    isins = sample_isins(args.isins_from, args.isin_col, args.sample_size, args.seed, args.where)
    if not isins:
        print(
            "Aucun ISIN dans l'échantillon : vérifier --isins-from et --isin-col", file=sys.stderr
        )
        return 1
    done = already_done(raw_path)
    todo = [isin for isin in isins if isin not in done]
    mode = "avec" if api_key else "sans"
    print(
        f"{len(isins)} ISIN tirés, {len(done & set(isins))} déjà interrogés, "
        f"{len(todo)} à interroger"
    )
    print(f"{mode} clé : lots de {batch_size}, {interval} s entre deux requêtes")

    try:
        with raw_path.open("a", encoding="utf-8") as raw_file:
            for start in range(0, len(todo), batch_size):
                batch = todo[start : start + batch_size]
                results = post_batch(args.api_url, api_key, batch)
                stamp = datetime.now(UTC).isoformat(timespec="seconds")
                for isin, result in zip(batch, results, strict=True):
                    kind, message, data = classify(result)
                    line = {
                        "isin": isin,
                        "requested_at": stamp,
                        "kind": kind,
                        "message": message,
                        "data": data,
                    }
                    raw_file.write(json.dumps(line, ensure_ascii=False) + "\n")
                raw_file.flush()
                print(f"  {min(start + batch_size, len(todo))}/{len(todo)}", flush=True)
                time.sleep(interval)
    except ApiError as error:
        print(
            f"Arrêt : {error}. Après correction, relancer la même commande pour reprendre.",
            file=sys.stderr,
        )
        return 1

    n_rows = write_flat(raw_path, flat_path, set(isins))
    to_parquet(flat_path, out)
    print(f"{out} écrit ({n_rows} lignes)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
