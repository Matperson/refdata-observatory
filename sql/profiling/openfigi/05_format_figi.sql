-- Question : les FIGI, FIGI composites et FIGI de classe d'actions respectent-ils la forme décrite par OpenFIGI ?
-- Dimension : validité de forme
-- Règles de la FAQ OpenFIGI : 12 caractères, 3e caractère G, pas de voyelle en positions 4 à 11, 12e caractère chiffre. La clé de contrôle est vérifiée par scripts/check_identifiers.py.

WITH valeurs AS (
    SELECT 'figi' AS colonne, figi AS v FROM read_parquet('data/samples/openfigi/mapping.parquet')
    UNION ALL
    SELECT 'compositeFIGI', compositeFIGI FROM read_parquet('data/samples/openfigi/mapping.parquet')
    UNION ALL
    SELECT 'shareClassFIGI', shareClassFIGI FROM read_parquet('data/samples/openfigi/mapping.parquet')
)
SELECT colonne,
       COUNT(v) AS renseignes,
       COUNT(*) FILTER (WHERE v IS NOT NULL AND length(v) <> 12) AS mauvaise_longueur,
       COUNT(*) FILTER (WHERE v IS NOT NULL AND NOT regexp_matches(v, '^[0-9A-Z]+$')) AS mauvais_caracteres,
       COUNT(*) FILTER (WHERE v IS NOT NULL AND length(v) = 12 AND substr(v, 3, 1) <> 'G') AS troisieme_pas_g,
       COUNT(*) FILTER (WHERE v IS NOT NULL AND length(v) = 12 AND regexp_matches(substr(v, 4, 8), '[AEIOU]')) AS avec_voyelle,
       COUNT(*) FILTER (WHERE v IS NOT NULL AND length(v) = 12 AND NOT regexp_matches(substr(v, 12, 1), '[0-9]')) AS cle_non_numerique
FROM valeurs
GROUP BY colonne
ORDER BY colonne;

SELECT substr(figi, 1, 2) AS prefixe, COUNT(DISTINCT figi) AS figi
FROM read_parquet('data/samples/openfigi/mapping.parquet')
WHERE figi IS NOT NULL
GROUP BY 1
ORDER BY figi DESC;
