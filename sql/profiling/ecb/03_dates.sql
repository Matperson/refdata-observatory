-- Question : les dates sont-elles valides, uniques, des jours ouvrés, et quels jours ouvrés manquent ?
-- Dimension : validité et complétude
-- Les jours sans taux annoncés par la BCE sont ceux où TARGET est fermé. On mesure les jours ouvrés absents sans les expliquer.

SELECT source,
       COUNT(*) FILTER (WHERE date IS NULL) AS dates_nulles,
       COUNT(*) FILTER (WHERE date IS NOT NULL AND NOT regexp_full_match(date, '^[0-9]{4}-[0-9]{2}-[0-9]{2}$')) AS forme_incorrecte,
       COUNT(*) FILTER (WHERE date IS NOT NULL AND TRY_CAST(date AS DATE) IS NULL) AS date_illisible,
       COUNT(*) - COUNT(DISTINCT (date, currency)) AS couples_date_devise_en_trop,
       COUNT(DISTINCT date) FILTER (WHERE isodow(TRY_CAST(date AS DATE)) IN (6, 7)) AS jours_de_week_end
FROM read_parquet('data/samples/ecb/*_long.parquet')
GROUP BY source
ORDER BY source;

WITH jours AS (SELECT DISTINCT source, jour_n, date FROM read_parquet('data/samples/ecb/*_long.parquet')),
paires AS (SELECT source, date, LAG(date) OVER (PARTITION BY source ORDER BY jour_n) AS date_precedente FROM jours)
SELECT source,
       COUNT(*) FILTER (WHERE date < date_precedente) AS jours_plus_anciens_que_le_precedent,
       COUNT(*) FILTER (WHERE date > date_precedente) AS jours_plus_recents_que_le_precedent,
       COUNT(*) FILTER (WHERE date = date_precedente) AS jours_egaux
FROM paires
GROUP BY source
ORDER BY source;

WITH bornes AS (
    SELECT MIN(CAST(date AS DATE)) AS premier, MAX(CAST(date AS DATE)) AS dernier
    FROM read_parquet('data/samples/ecb/xml_hist_long.parquet')
),
calendrier AS (
    SELECT CAST(t.g AS DATE) AS d FROM bornes, generate_series(bornes.premier, bornes.dernier, INTERVAL 1 DAY) AS t(g)
),
presents AS (SELECT DISTINCT CAST(date AS DATE) AS d FROM read_parquet('data/samples/ecb/xml_hist_long.parquet'))
SELECT COUNT(*) FILTER (WHERE isodow(c.d) <= 5) AS jours_ouvres_du_calendrier,
       COUNT(*) FILTER (WHERE isodow(c.d) <= 5 AND p.d IS NULL) AS jours_ouvres_sans_taux,
       COUNT(*) FILTER (WHERE isodow(c.d) <= 5 AND p.d IS NOT NULL) AS jours_ouvres_avec_taux
FROM calendrier c LEFT JOIN presents p USING (d);

WITH bornes AS (
    SELECT MIN(CAST(date AS DATE)) AS premier, MAX(CAST(date AS DATE)) AS dernier
    FROM read_parquet('data/samples/ecb/xml_hist_long.parquet')
),
calendrier AS (
    SELECT CAST(t.g AS DATE) AS d FROM bornes, generate_series(bornes.premier, bornes.dernier, INTERVAL 1 DAY) AS t(g)
),
presents AS (SELECT DISTINCT CAST(date AS DATE) AS d FROM read_parquet('data/samples/ecb/xml_hist_long.parquet'))
SELECT strftime(c.d, '%m-%d') AS mois_jour, COUNT(*) AS fois_sans_taux
FROM calendrier c LEFT JOIN presents p USING (d)
WHERE isodow(c.d) <= 5 AND p.d IS NULL
GROUP BY 1
ORDER BY fois_sans_taux DESC, mois_jour
LIMIT 12;

SELECT strftime(CAST(date AS DATE), '%m-%d') AS mois_jour, COUNT(DISTINCT date) AS jours_avec_taux
FROM read_parquet('data/samples/ecb/xml_hist_long.parquet')
WHERE strftime(CAST(date AS DATE), '%m-%d') IN ('01-01', '05-01', '12-25', '12-26')
GROUP BY 1
ORDER BY 1;
