-- Question : qui sont les ISIN sans FIGI, les ISIN classés Corp et les exchCode douteux, et l'échantillon est-il représentatif de FIRDS ?
-- Dimension : exhaustivité et représentativité
-- Contrôles ajoutés après la lecture des premières mesures. Les dates de FIRDS peuvent être typées TIMESTAMP, on les lit donc en texte.

SELECT 'FIRDS (tous les ISIN)' AS population, substr(FinInstrmGnlAttrbts_Id, 1, 2) AS prefixe_isin,
       COUNT(DISTINCT FinInstrmGnlAttrbts_Id) AS isin,
       ROUND(100.0 * COUNT(DISTINCT FinInstrmGnlAttrbts_Id)
             / SUM(COUNT(DISTINCT FinInstrmGnlAttrbts_Id)) OVER (), 2) AS pct
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true)
GROUP BY 2
ORDER BY isin DESC
LIMIT 8;

SELECT 'ISIN sans FIGI' AS bloc, TradgVnRltdAttrbts_Id AS mic, COUNT(DISTINCT FinInstrmGnlAttrbts_Id) AS isin
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true)
WHERE FinInstrmGnlAttrbts_Id IN (SELECT isin FROM read_parquet('data/samples/openfigi/mapping.parquet') WHERE kind <> 'data')
GROUP BY ALL
ORDER BY isin DESC
LIMIT 10;

WITH par_isin AS (
    SELECT FinInstrmGnlAttrbts_Id AS isin,
           MIN(substr(CAST(TradgVnRltdAttrbts_FrstTradDt AS VARCHAR), 1, 4)) AS annee_premiere_negociation,
           COUNT(TradgVnRltdAttrbts_TermntnDt) > 0 AS a_une_date_de_fin
    FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true)
    WHERE FinInstrmGnlAttrbts_Id IN (SELECT isin FROM read_parquet('data/samples/openfigi/mapping.parquet'))
    GROUP BY 1
),
reponse AS (
    SELECT isin, MIN(kind) AS kind FROM read_parquet('data/samples/openfigi/mapping.parquet') GROUP BY isin
)
SELECT CASE WHEN r.kind = 'data' THEN 'trouvés' ELSE 'sans FIGI' END AS groupe,
       p.annee_premiere_negociation, COUNT(*) AS isin,
       COUNT(*) FILTER (WHERE p.a_une_date_de_fin) AS avec_date_de_fin
FROM par_isin p JOIN reponse r USING (isin)
GROUP BY ALL
ORDER BY groupe, p.annee_premiere_negociation;

SELECT f.FinInstrmGnlAttrbts_Id AS isin, f.FinInstrmGnlAttrbts_ClssfctnTp AS cfi,
       f.TradgVnRltdAttrbts_Id AS mic, f.FinInstrmGnlAttrbts_FullNm AS nom
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true) f
WHERE f.FinInstrmGnlAttrbts_Id IN (SELECT isin FROM read_parquet('data/samples/openfigi/mapping.parquet') WHERE kind <> 'data')
ORDER BY f.FinInstrmGnlAttrbts_Id
LIMIT 12;

WITH corp AS (
    SELECT DISTINCT isin FROM read_parquet('data/samples/openfigi/mapping.parquet') WHERE marketSector = 'Corp'
)
SELECT substr(f.FinInstrmGnlAttrbts_ClssfctnTp, 1, 2) AS cfi_2_premieres_lettres,
       COUNT(DISTINCT f.FinInstrmGnlAttrbts_Id) AS isin_corp
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true) f
WHERE f.FinInstrmGnlAttrbts_Id IN (SELECT isin FROM corp)
GROUP BY 1
ORDER BY isin_corp DESC;

SELECT m.marketSector, m.securityType, COUNT(DISTINCT m.isin) AS isin, COUNT(*) AS lignes, MIN(m.name) AS un_nom
FROM read_parquet('data/samples/openfigi/mapping.parquet') m
WHERE m.kind = 'data'
GROUP BY ALL
ORDER BY isin DESC;

SELECT isin, figi, exchCode, name, securityType2
FROM read_parquet('data/samples/openfigi/mapping.parquet')
WHERE upper(trim(exchCode)) IN ('NULL', 'N/A', 'NA', 'NONE', '-')
ORDER BY isin, figi;
