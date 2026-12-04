-- Question : comment les ISIN trouvés ou non par OpenFIGI se comparent-ils à leur description dans FIRDS ?
-- Dimension : cohérence entre sources
-- La première lettre du code CFI de FIRDS donne la catégorie (E actions, D dette, C fonds, etc.). Un lieu de négociation FIRDS (MIC) n'est pas un code de bourse OpenFIGI (exchCode) : on compare des nombres, pas des codes.

WITH firds AS (
    SELECT FinInstrmGnlAttrbts_Id AS isin,
           COUNT(DISTINCT TradgVnRltdAttrbts_Id) AS n_mic,
           MIN(substr(FinInstrmGnlAttrbts_ClssfctnTp, 1, 1)) AS categorie_cfi
    FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true)
    WHERE FinInstrmGnlAttrbts_Id IN (SELECT isin FROM read_parquet('data/samples/openfigi/mapping.parquet'))
    GROUP BY 1
),
figi AS (
    SELECT isin, COUNT(figi) AS n_figi
    FROM read_parquet('data/samples/openfigi/mapping.parquet')
    GROUP BY isin
)
SELECT COALESCE(f.categorie_cfi, '(absent de FIRDS)') AS categorie_cfi,
       COUNT(*) AS isin,
       COUNT(*) FILTER (WHERE g.n_figi > 0) AS trouves,
       ROUND(100.0 * COUNT(*) FILTER (WHERE g.n_figi > 0) / COUNT(*), 2) AS pct_trouves
FROM figi g LEFT JOIN firds f USING (isin)
GROUP BY 1
ORDER BY isin DESC;

WITH firds AS (
    SELECT FinInstrmGnlAttrbts_Id AS isin, COUNT(DISTINCT TradgVnRltdAttrbts_Id) AS n_mic
    FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true)
    WHERE FinInstrmGnlAttrbts_Id IN (SELECT isin FROM read_parquet('data/samples/openfigi/mapping.parquet'))
    GROUP BY 1
),
figi AS (
    SELECT isin, COUNT(figi) AS n_figi
    FROM read_parquet('data/samples/openfigi/mapping.parquet')
    GROUP BY isin
)
SELECT CASE WHEN f.n_mic >= 4 THEN '4 et plus' ELSE CAST(f.n_mic AS VARCHAR) END AS lieux_firds,
       CASE WHEN g.n_figi >= 4 THEN '4 et plus' ELSE CAST(g.n_figi AS VARCHAR) END AS figi_openfigi,
       COUNT(*) AS isin
FROM figi g JOIN firds f USING (isin)
GROUP BY ALL
ORDER BY lieux_firds, figi_openfigi;
