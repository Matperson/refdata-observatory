-- Questions : les dates extrêmes sont-elles des valeurs « bouchon » ? la date de fin est-elle un
-- bouchon ? que vaut le délai de publication une fois ces valeurs écartées ? quelles lignes
-- portent une devise retirée ? un même ISIN a-t-il des noms différents selon le lieu ?
-- Dimension : validité, cohérence

-- 1. Dates de première négociation avant 1971 ou dans le futur : lesquelles, et combien de fois ?
SELECT d AS date_premiere_neg, COUNT(*) AS n
FROM (SELECT TRY_CAST(TradgVnRltdAttrbts_FrstTradDt AS DATE) AS d
      FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true))
WHERE d < DATE '1971-01-01' OR d > current_date
GROUP BY 1
ORDER BY n DESC, 1
LIMIT 20;

-- 2. Dates de fin de négociation les plus fréquentes (un bouchon ressort en tête)
SELECT TRY_CAST(TradgVnRltdAttrbts_TermntnDt AS DATE) AS date_fin, COUNT(*) AS n
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true)
WHERE TradgVnRltdAttrbts_TermntnDt IS NOT NULL
GROUP BY 1
ORDER BY n DESC
LIMIT 10;

-- 3. Délai de publication une fois les dates extrêmes écartées
WITH delais AS (
    SELECT date_diff('day', TRY_CAST(TradgVnRltdAttrbts_FrstTradDt AS DATE),
                            TRY_CAST(TechAttrbts_PblctnPrd_FrDt AS DATE)) AS jours
    FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true)
    WHERE TRY_CAST(TradgVnRltdAttrbts_FrstTradDt AS DATE) BETWEEN DATE '1971-01-01' AND current_date
)
SELECT COUNT(*) AS lignes, MIN(jours) AS min_jours, quantile_cont(jours, 0.5) AS mediane_jours,
       quantile_cont(jours, 0.95) AS p95_jours, MAX(jours) AS max_jours,
       COUNT(*) FILTER (WHERE jours < 0) AS negatifs
FROM delais;

-- 4. Devises retirées ou spéciales : combien de lignes, quels instruments (échantillon)
SELECT FinInstrmGnlAttrbts_NtnlCcy AS devise, COUNT(*) AS lignes,
       COUNT(DISTINCT FinInstrmGnlAttrbts_Id) AS isin
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true)
WHERE FinInstrmGnlAttrbts_NtnlCcy IN ('XXX', 'SKK', 'HRK', 'DEM', 'BGN')
GROUP BY 1
ORDER BY lignes DESC;

-- 5. ISIN dont le nom complet diffère d'un lieu de négociation à l'autre
SELECT COUNT(*) AS isin_avec_noms_differents
FROM (SELECT FinInstrmGnlAttrbts_Id
      FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true)
      GROUP BY 1
      HAVING COUNT(DISTINCT FinInstrmGnlAttrbts_FullNm) > 1);
