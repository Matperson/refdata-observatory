-- Question : quelle part des ISIN interrogés est retrouvée dans OpenFIGI, selon la famille d'instrument, et une jointure naïve multiplie-t-elle les lignes ?
-- Dimension : cohérence entre sources
-- Population : les ISIN de l'échantillon interrogé (data/samples/openfigi/mapping.parquet), pas tout FIRDS. La famille d'instrument est formée par les deux premières lettres du code CFI.

WITH par_isin AS (
    SELECT isin, bool_or(kind = 'data') AS trouve
    FROM read_parquet('data/samples/openfigi/mapping.parquet')
    GROUP BY 1
)
SELECT COUNT(*) AS isin_interroges,
       COUNT(*) FILTER (WHERE trouve) AS trouves,
       COUNT(*) FILTER (WHERE NOT trouve) AS non_trouves,
       ROUND(100.0 * COUNT(*) FILTER (WHERE trouve) / COUNT(*), 2) AS taux_trouves_pct
FROM par_isin;

WITH par_isin AS (
    SELECT isin, bool_or(kind = 'data') AS trouve
    FROM read_parquet('data/samples/openfigi/mapping.parquet')
    GROUP BY 1
),
firds AS (
    SELECT FinInstrmGnlAttrbts_Id AS isin, MIN(substr(FinInstrmGnlAttrbts_ClssfctnTp, 1, 2)) AS famille_cfi
    FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true)
    GROUP BY 1
)
SELECT coalesce(f.famille_cfi, '(ISIN absent de FIRDS)') AS famille_cfi,
       COUNT(*) AS isin,
       COUNT(*) FILTER (WHERE p.trouve) AS trouves,
       ROUND(100.0 * COUNT(*) FILTER (WHERE p.trouve) / COUNT(*), 2) AS taux_trouves_pct
FROM par_isin p LEFT JOIN firds f ON f.isin = p.isin
GROUP BY 1
ORDER BY isin DESC
LIMIT 15;

WITH naive AS (
    SELECT COUNT(*) AS lignes_apres
    FROM read_parquet('data/samples/openfigi/mapping.parquet') m
    JOIN read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true) f
      ON f.FinInstrmGnlAttrbts_Id = m.isin
)
SELECT (SELECT COUNT(*) FROM read_parquet('data/samples/openfigi/mapping.parquet')) AS lignes_openfigi_avant,
       lignes_apres AS lignes_apres_jointure_naive_sur_isin,
       ROUND(1.0 * lignes_apres / (SELECT COUNT(*) FROM read_parquet('data/samples/openfigi/mapping.parquet')), 2)
           AS facteur_de_multiplication
FROM naive;

WITH par_isin AS (
    SELECT isin, COUNT(*) FILTER (WHERE figi IS NOT NULL) AS figi
    FROM read_parquet('data/samples/openfigi/mapping.parquet')
    GROUP BY 1
)
SELECT CASE WHEN figi = 0 THEN 'aucun FIGI' WHEN figi = 1 THEN '1 FIGI'
            WHEN figi < 10 THEN '2 à 9 FIGI' WHEN figi < 50 THEN '10 à 49 FIGI' ELSE '50 FIGI ou plus' END AS figi_par_isin,
       COUNT(*) AS isin
FROM par_isin
GROUP BY 1
ORDER BY MIN(figi);
