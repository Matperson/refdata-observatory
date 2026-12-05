-- Question : quelles devises existent, lesquelles ont disparu, et les deux formats listent-ils les mêmes ?
-- Dimension : exhaustivité et cohérence
-- Un taux n'existe pour un jour que s'il n'est pas N/A. Une devise disparue a son dernier taux avant le dernier jour du fichier.

WITH par_devise AS (
    SELECT currency,
           COUNT(*) FILTER (WHERE rate_raw <> 'N/A') AS jours_avec_taux,
           COUNT(*) FILTER (WHERE rate_raw = 'N/A') AS jours_n_a,
           MIN(date) FILTER (WHERE rate_raw <> 'N/A') AS premier_taux,
           MAX(date) FILTER (WHERE rate_raw <> 'N/A') AS dernier_taux
    FROM read_parquet('data/samples/ecb/csv_long.parquet')
    GROUP BY currency
)
SELECT currency, jours_avec_taux, jours_n_a, premier_taux, dernier_taux
FROM par_devise
WHERE dernier_taux < (SELECT MAX(date) FROM read_parquet('data/samples/ecb/csv_long.parquet'))
   OR dernier_taux IS NULL
ORDER BY dernier_taux, currency;

WITH csv AS (SELECT DISTINCT currency FROM read_parquet('data/samples/ecb/csv_long.parquet')),
xml AS (SELECT DISTINCT currency FROM read_parquet('data/samples/ecb/xml_hist_long.parquet')),
actives AS (
    SELECT DISTINCT currency FROM read_parquet('data/samples/ecb/csv_long.parquet')
    WHERE rate_raw <> 'N/A' AND date = (SELECT MAX(date) FROM read_parquet('data/samples/ecb/csv_long.parquet'))
)
SELECT (SELECT COUNT(*) FROM csv) AS devises_csv,
       (SELECT COUNT(*) FROM xml) AS devises_xml,
       (SELECT COUNT(*) FROM actives) AS devises_avec_taux_le_dernier_jour,
       (SELECT COUNT(*) FROM csv WHERE currency NOT IN (SELECT currency FROM xml)) AS seulement_csv,
       (SELECT COUNT(*) FROM xml WHERE currency NOT IN (SELECT currency FROM csv)) AS seulement_xml,
       (SELECT COUNT(*) FROM csv WHERE NOT regexp_full_match(currency, '^[A-Z]{3}$')) AS code_de_forme_incorrecte,
       (SELECT COUNT(*) FROM csv WHERE currency = 'EUR') AS eur_dans_la_liste;

WITH par_devise AS (
    SELECT currency,
           MIN(date) FILTER (WHERE rate_raw <> 'N/A') AS premier_taux,
           MAX(date) FILTER (WHERE rate_raw <> 'N/A') AS dernier_taux
    FROM read_parquet('data/samples/ecb/csv_long.parquet')
    GROUP BY currency
)
SELECT p.currency, COUNT(*) AS jours_n_a_dans_la_periode
FROM par_devise p
JOIN read_parquet('data/samples/ecb/csv_long.parquet') c ON c.currency = p.currency
WHERE c.rate_raw = 'N/A' AND c.date BETWEEN p.premier_taux AND p.dernier_taux
GROUP BY p.currency
ORDER BY jours_n_a_dans_la_periode DESC, p.currency
LIMIT 12;
