-- quel délai entre la date de première négociation et le début de la période de publication ?
-- Dimension : fraîcheur
-- Un délai négatif veut dire que l'instrument est publié avant sa première négociation.

WITH delais AS (
    SELECT date_diff('day', TRY_CAST(TradgVnRltdAttrbts_FrstTradDt AS DATE),
                            TRY_CAST(TechAttrbts_PblctnPrd_FrDt AS DATE)) AS jours
    FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true)
)
SELECT
    COUNT(jours)                       AS lignes_calculables,
    MIN(jours)                         AS min_jours,
    quantile_cont(jours, 0.5)          AS mediane_jours,
    quantile_cont(jours, 0.95)         AS p95_jours,
    MAX(jours)                         AS max_jours,
    COUNT(*) FILTER (WHERE jours < 0)  AS negatifs
FROM delais;
