-- combien d'instruments par émetteur ? Quels émetteurs sont extrêmes ?
-- Dimension : aberrations
-- Un instrument (ISIN) est compté une fois, même s'il est coté sur plusieurs lieux.

WITH par_emetteur AS (
    SELECT Issr AS lei, COUNT(DISTINCT FinInstrmGnlAttrbts_Id) AS instruments
    FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true)
    WHERE Issr IS NOT NULL
    GROUP BY 1
)
SELECT
    COUNT(*)                           AS emetteurs,
    MIN(instruments)                   AS min,
    quantile_cont(instruments, 0.5)    AS mediane,
    quantile_cont(instruments, 0.99)   AS p99,
    MAX(instruments)                   AS max
FROM par_emetteur;

-- Les 10 émetteurs avec le plus d'instruments
SELECT Issr AS lei, COUNT(DISTINCT FinInstrmGnlAttrbts_Id) AS instruments
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true)
WHERE Issr IS NOT NULL
GROUP BY 1
ORDER BY instruments DESC
LIMIT 10;
