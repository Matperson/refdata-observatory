-- Question : quelles valeurs prennent les champs de classification renvoyés par OpenFIGI ?
-- Dimension : distribution
-- Les valeurs exactes sont celles de l'API. Leur définition est dans la documentation OpenFIGI.

SELECT 'marketSector' AS champ, COALESCE(marketSector, '(absent)') AS valeur, COUNT(*) AS lignes
FROM read_parquet('data/samples/openfigi/mapping.parquet') WHERE kind = 'data' GROUP BY ALL
UNION ALL
SELECT 'securityType', COALESCE(securityType, '(absent)'), COUNT(*)
FROM read_parquet('data/samples/openfigi/mapping.parquet') WHERE kind = 'data' GROUP BY ALL
UNION ALL
SELECT 'securityType2', COALESCE(securityType2, '(absent)'), COUNT(*)
FROM read_parquet('data/samples/openfigi/mapping.parquet') WHERE kind = 'data' GROUP BY ALL
ORDER BY champ, lignes DESC;

SELECT COALESCE(exchCode, '(absent)') AS exchCode, COUNT(*) AS lignes,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct
FROM read_parquet('data/samples/openfigi/mapping.parquet')
WHERE kind = 'data'
GROUP BY ALL
ORDER BY lignes DESC
LIMIT 25;

SELECT COALESCE(metadata, '(absent)') AS metadata, COUNT(*) AS lignes
FROM read_parquet('data/samples/openfigi/mapping.parquet')
WHERE kind = 'data'
GROUP BY ALL
ORDER BY lignes DESC;
