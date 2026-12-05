-- Question : les taux sont-ils des nombres positifs, avec quelle précision, et lesquels varient le plus ?
-- Dimension : validité et précision
-- Les taux N/A du CSV sont exclus. Le taux reste lu en texte pour compter les décimales et les zéros finaux.

SELECT source,
       COUNT(*) AS taux,
       COUNT(*) FILTER (WHERE TRY_CAST(rate_raw AS DOUBLE) IS NULL) AS illisibles,
       COUNT(*) FILTER (WHERE TRY_CAST(rate_raw AS DOUBLE) <= 0) AS nuls_ou_negatifs,
       COUNT(*) FILTER (WHERE NOT regexp_full_match(rate_raw, '^[0-9]+(\.[0-9]+)?$')) AS forme_incorrecte,
       COUNT(*) FILTER (WHERE rate_raw LIKE '%.%0') AS avec_zero_final_apres_virgule,
       MIN(TRY_CAST(rate_raw AS DOUBLE)) AS minimum,
       MAX(TRY_CAST(rate_raw AS DOUBLE)) AS maximum
FROM read_parquet('data/samples/ecb/*_long.parquet')
WHERE rate_raw IS NOT NULL AND rate_raw <> 'N/A'
GROUP BY source
ORDER BY source;

SELECT source,
       CASE WHEN contains(rate_raw, '.') THEN length(split_part(rate_raw, '.', 2)) ELSE 0 END AS decimales,
       COUNT(*) AS taux
FROM read_parquet('data/samples/ecb/*_long.parquet')
WHERE rate_raw IS NOT NULL AND rate_raw <> 'N/A'
GROUP BY ALL
ORDER BY source, decimales;

SELECT currency, MIN(TRY_CAST(rate_raw AS DOUBLE)) AS minimum, MAX(TRY_CAST(rate_raw AS DOUBLE)) AS maximum,
       ROUND(MAX(TRY_CAST(rate_raw AS DOUBLE)) / MIN(TRY_CAST(rate_raw AS DOUBLE)), 1) AS rapport_max_min
FROM read_parquet('data/samples/ecb/xml_hist_long.parquet')
WHERE TRY_CAST(rate_raw AS DOUBLE) > 0
GROUP BY currency
ORDER BY rapport_max_min DESC
LIMIT 12;
