-- Question : le CSV, le XML historique et le XML du jour disent-ils la même chose ?
-- Dimension : cohérence entre formats
-- On compare les taux renseignés (N/A exclus) couple par couple. Un texte différent avec une valeur égale est une simple différence de mise en forme.

WITH c AS (SELECT date, currency, rate_raw FROM read_parquet('data/samples/ecb/csv_long.parquet') WHERE rate_raw <> 'N/A'),
x AS (SELECT date, currency, rate_raw FROM read_parquet('data/samples/ecb/xml_hist_long.parquet'))
SELECT COUNT(*) FILTER (WHERE x.date IS NULL) AS seulement_csv,
       COUNT(*) FILTER (WHERE c.date IS NULL) AS seulement_xml,
       COUNT(*) FILTER (WHERE c.date IS NOT NULL AND x.date IS NOT NULL) AS dans_les_deux,
       COUNT(*) FILTER (WHERE c.date IS NOT NULL AND x.date IS NOT NULL AND c.rate_raw <> x.rate_raw) AS texte_different,
       COUNT(*) FILTER (WHERE c.date IS NOT NULL AND x.date IS NOT NULL
                        AND TRY_CAST(c.rate_raw AS DECIMAL(24, 8)) <> TRY_CAST(x.rate_raw AS DECIMAL(24, 8))) AS valeur_differente
FROM c FULL OUTER JOIN x ON c.date = x.date AND c.currency = x.currency;

WITH c AS (SELECT date, currency, rate_raw FROM read_parquet('data/samples/ecb/csv_long.parquet') WHERE rate_raw <> 'N/A'),
x AS (SELECT date, currency, rate_raw FROM read_parquet('data/samples/ecb/xml_hist_long.parquet'))
SELECT COALESCE(c.date, x.date) AS date, COALESCE(c.currency, x.currency) AS devise,
       c.rate_raw AS taux_csv, x.rate_raw AS taux_xml
FROM c FULL OUTER JOIN x ON c.date = x.date AND c.currency = x.currency
WHERE c.date IS NULL OR x.date IS NULL OR TRY_CAST(c.rate_raw AS DECIMAL(24, 8)) <> TRY_CAST(x.rate_raw AS DECIMAL(24, 8))
ORDER BY 1, 2
LIMIT 10;

WITH d AS (SELECT date, currency, rate_raw FROM read_parquet('data/samples/ecb/xml_daily_long.parquet')),
h AS (SELECT date, currency, rate_raw FROM read_parquet('data/samples/ecb/xml_hist_long.parquet'))
SELECT COUNT(*) AS taux_du_jour,
       COUNT(*) FILTER (WHERE h.date IS NULL) AS absents_de_l_historique,
       COUNT(*) FILTER (WHERE h.date IS NOT NULL AND d.rate_raw <> h.rate_raw) AS texte_different,
       COUNT(*) FILTER (WHERE h.date IS NOT NULL
                        AND TRY_CAST(d.rate_raw AS DECIMAL(24, 8)) <> TRY_CAST(h.rate_raw AS DECIMAL(24, 8))) AS valeur_differente,
       (SELECT COUNT(*) FROM h WHERE h.date = (SELECT MAX(date) FROM d)) AS taux_historique_meme_jour
FROM d LEFT JOIN h ON d.date = h.date AND d.currency = h.currency;
