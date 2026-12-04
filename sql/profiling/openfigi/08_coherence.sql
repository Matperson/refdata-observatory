-- Question : les champs renvoyés pour un même ISIN sont-ils cohérents entre eux ?
-- Dimension : cohérence
-- Un FIGI composite regroupe les lignes de cotation d'un même titre dans un pays. Un FIGI de classe d'actions regroupe les titres d'une même classe.

SELECT COUNT(*) AS lignes,
       COUNT(*) FILTER (WHERE compositeFIGI IS NULL) AS sans_composite,
       COUNT(*) FILTER (WHERE compositeFIGI = figi) AS figi_egal_composite,
       COUNT(*) FILTER (WHERE shareClassFIGI IS NULL) AS sans_classe,
       COUNT(*) FILTER (WHERE shareClassFIGI = figi) AS figi_egal_classe
FROM read_parquet('data/samples/openfigi/mapping.parquet')
WHERE kind = 'data';

SELECT COUNT(*) AS isin_avec_figi,
       COUNT(*) FILTER (WHERE n_noms > 1) AS isin_plusieurs_noms,
       COUNT(*) FILTER (WHERE n_secteurs > 1) AS isin_plusieurs_secteurs,
       COUNT(*) FILTER (WHERE n_types > 1) AS isin_plusieurs_types
FROM (
    SELECT isin, COUNT(DISTINCT name) AS n_noms, COUNT(DISTINCT marketSector) AS n_secteurs,
           COUNT(DISTINCT securityType2) AS n_types
    FROM read_parquet('data/samples/openfigi/mapping.parquet')
    WHERE kind = 'data'
    GROUP BY isin
);

SELECT COALESCE(marketSector, '(absent)') AS marketSector,
       COALESCE(securityType2, '(absent)') AS securityType2,
       COUNT(*) AS lignes
FROM read_parquet('data/samples/openfigi/mapping.parquet')
WHERE kind = 'data'
GROUP BY ALL
ORDER BY lignes DESC
LIMIT 20;
