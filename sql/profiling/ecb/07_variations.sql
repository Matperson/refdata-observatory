-- Question : quelles sont les plus fortes variations d'un jour à l'autre, et à quelles dates ?
-- Dimension : plausibilité
-- On compare deux jours consécutifs disponibles pour une même devise. Une très forte variation peut être un vrai mouvement ou un changement de définition de la devise, la requête ne tranche pas.

WITH s AS (
    SELECT currency, CAST(date AS DATE) AS d, TRY_CAST(rate_raw AS DOUBLE) AS r
    FROM read_parquet('data/samples/ecb/xml_hist_long.parquet')
),
v AS (
    SELECT currency, d, r,
           LAG(r) OVER (PARTITION BY currency ORDER BY d) AS r_precedent,
           LAG(d) OVER (PARTITION BY currency ORDER BY d) AS d_precedent
    FROM s
)
SELECT currency AS devise, d_precedent, d, r_precedent, r,
       ROUND(100.0 * (r / r_precedent - 1), 2) AS variation_pct
FROM v
WHERE r_precedent > 0
ORDER BY abs(r / r_precedent - 1) DESC
LIMIT 15;

WITH s AS (
    SELECT currency, CAST(date AS DATE) AS d, TRY_CAST(rate_raw AS DOUBLE) AS r
    FROM read_parquet('data/samples/ecb/xml_hist_long.parquet')
),
v AS (
    SELECT currency, r, LAG(r) OVER (PARTITION BY currency ORDER BY d) AS r_precedent FROM s
)
SELECT currency AS devise,
       COUNT(*) FILTER (WHERE r_precedent > 0) AS variations,
       COUNT(*) FILTER (WHERE r_precedent > 0 AND abs(r / r_precedent - 1) > 0.05) AS plus_de_5_pct,
       COUNT(*) FILTER (WHERE r_precedent > 0 AND abs(r / r_precedent - 1) > 0.20) AS plus_de_20_pct
FROM v
GROUP BY currency
HAVING COUNT(*) FILTER (WHERE r_precedent > 0 AND abs(r / r_precedent - 1) > 0.05) > 0
ORDER BY plus_de_5_pct DESC, currency
LIMIT 12;
