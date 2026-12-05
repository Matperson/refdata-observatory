-- Question : quelle part des ISIN de FIRDS a une devise convertible avec un taux BCE actuel ?
-- Dimension : cohérence entre sources
-- Comptage au grain de l'ISIN et non de la devise. Un ISIN qui a plusieurs devises dans FIRDS est mis à part. Une devise BCE est actuelle si son dernier taux est celui du dernier jour du fichier BCE. L'euro est la monnaie de base et XXX un code ISO spécial.

WITH par_isin AS (
    SELECT FinInstrmGnlAttrbts_Id AS isin,
           COUNT(DISTINCT FinInstrmGnlAttrbts_NtnlCcy) AS n_devises,
           MIN(FinInstrmGnlAttrbts_NtnlCcy) AS devise
    FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true)
    GROUP BY 1
),
bce AS (
    SELECT currency, MAX(date) FILTER (WHERE rate_raw <> 'N/A') AS dernier_taux
    FROM read_parquet('data/samples/ecb/csv_long.parquet')
    GROUP BY currency
),
dernier_jour AS (SELECT MAX(date) AS d FROM read_parquet('data/samples/ecb/csv_long.parquet'))
SELECT CASE WHEN i.n_devises > 1 THEN 'plusieurs devises dans FIRDS'
            WHEN i.devise IS NULL THEN 'devise absente dans FIRDS'
            WHEN i.devise = 'EUR' THEN 'EUR (monnaie de base, pas de taux)'
            WHEN i.devise = 'XXX' THEN 'XXX (aucune devise)'
            WHEN b.currency IS NULL THEN 'devise absente de la liste BCE'
            WHEN b.dernier_taux < (SELECT d FROM dernier_jour) THEN 'taux BCE arrêté'
            ELSE 'taux BCE actuel' END AS statut,
       COUNT(*) AS isin,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS part_pct
FROM par_isin i LEFT JOIN bce b ON b.currency = i.devise
GROUP BY 1
ORDER BY isin DESC;
