-- Question : les devises des instruments de FIRDS ont-elles un taux BCE, et ce taux est-il encore publié ?
-- Dimension : cohérence entre sources
-- Une devise BCE est dite actuelle si son dernier taux est celui du dernier jour du fichier. L'euro est la monnaie de base (aucun taux contre lui-même) et XXX un code ISO spécial, pas une devise.

WITH firds AS (
    SELECT FinInstrmGnlAttrbts_NtnlCcy AS devise,
           COUNT(DISTINCT FinInstrmGnlAttrbts_Id) AS isin,
           COUNT(*) AS lignes
    FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true)
    GROUP BY 1
),
bce AS (
    SELECT currency, MAX(date) FILTER (WHERE rate_raw <> 'N/A') AS dernier_taux
    FROM read_parquet('data/samples/ecb/csv_long.parquet')
    GROUP BY currency
)
SELECT CASE WHEN f.devise IS NULL THEN 'devise absente dans FIRDS'
            WHEN f.devise = 'EUR' THEN 'EUR (monnaie de base, pas de taux)'
            WHEN b.currency IS NULL THEN 'absente de la liste BCE'
            WHEN b.dernier_taux < (SELECT MAX(date) FROM read_parquet('data/samples/ecb/csv_long.parquet'))
                 THEN 'taux BCE arrêté'
            ELSE 'taux BCE actuel' END AS statut_bce,
       COUNT(*) AS devises,
       SUM(f.isin) AS isin_somme_par_devise,
       SUM(f.lignes) AS lignes
FROM firds f LEFT JOIN bce b ON b.currency = f.devise
GROUP BY 1
ORDER BY isin_somme_par_devise DESC;

WITH firds AS (
    SELECT FinInstrmGnlAttrbts_NtnlCcy AS devise, COUNT(DISTINCT FinInstrmGnlAttrbts_Id) AS isin
    FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true)
    GROUP BY 1
),
bce AS (
    SELECT currency, MAX(date) FILTER (WHERE rate_raw <> 'N/A') AS dernier_taux
    FROM read_parquet('data/samples/ecb/csv_long.parquet')
    GROUP BY currency
)
SELECT f.devise, f.isin, b.currency IS NOT NULL AS dans_la_liste_bce, b.dernier_taux
FROM firds f LEFT JOIN bce b ON b.currency = f.devise
WHERE f.devise <> 'EUR' AND (b.currency IS NULL OR b.dernier_taux < (SELECT MAX(date) FROM read_parquet('data/samples/ecb/csv_long.parquet')))
ORDER BY f.isin DESC
LIMIT 20;
