-- Question : combien de FIGI par ISIN, et ces FIGI partagent-ils un même FIGI composite et de classe d'actions ?
-- Dimension : cardinalité
-- Un ISIN identifie un titre, un FIGI identifie une ligne de cotation. Plusieurs FIGI par ISIN est donc normal.

WITH par_isin AS (
    SELECT isin, COUNT(figi) AS n_figi, COUNT(DISTINCT compositeFIGI) AS n_composite,
           COUNT(DISTINCT shareClassFIGI) AS n_classe
    FROM read_parquet('data/samples/openfigi/mapping.parquet')
    WHERE kind = 'data'
    GROUP BY isin
)
SELECT CASE WHEN n_figi = 1 THEN '1' WHEN n_figi = 2 THEN '2' WHEN n_figi = 3 THEN '3'
            WHEN n_figi BETWEEN 4 AND 9 THEN '4 à 9' WHEN n_figi BETWEEN 10 AND 49 THEN '10 à 49'
            ELSE '50 et plus' END AS figi_par_isin,
       COUNT(*) AS isin,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct
FROM par_isin
GROUP BY 1
ORDER BY MIN(n_figi);

WITH par_isin AS (
    SELECT isin, COUNT(figi) AS n_figi, COUNT(DISTINCT compositeFIGI) AS n_composite,
           COUNT(DISTINCT shareClassFIGI) AS n_classe
    FROM read_parquet('data/samples/openfigi/mapping.parquet')
    WHERE kind = 'data'
    GROUP BY isin
)
SELECT COUNT(*) AS isin,
       quantile_cont(n_figi, 0.5) AS mediane_figi,
       quantile_cont(n_figi, 0.99) AS p99_figi,
       MAX(n_figi) AS max_figi,
       COUNT(*) FILTER (WHERE n_composite > 1) AS isin_plusieurs_composites,
       COUNT(*) FILTER (WHERE n_classe > 1) AS isin_plusieurs_classes
FROM par_isin;

SELECT isin, COUNT(figi) AS n_figi
FROM read_parquet('data/samples/openfigi/mapping.parquet')
WHERE kind = 'data'
GROUP BY isin
ORDER BY n_figi DESC, isin
LIMIT 10;
