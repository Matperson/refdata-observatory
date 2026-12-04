-- Question : quelle part des ISIN trouve un FIGI, quels messages renvoie l'API sinon, et où sont les échecs ?
-- Dimension : exhaustivité
-- Le pays est lu dans les deux premiers caractères de l'ISIN (code pays ou préfixe spécial comme XS).

SELECT kind AS genre_reponse, COALESCE(message, '(aucun message)') AS message, COUNT(DISTINCT isin) AS isin
FROM read_parquet('data/samples/openfigi/mapping.parquet')
WHERE kind <> 'data'
GROUP BY ALL
ORDER BY isin DESC;

SELECT substr(isin, 1, 2) AS prefixe_isin,
       COUNT(DISTINCT isin) AS isin,
       COUNT(DISTINCT isin) FILTER (WHERE kind = 'data') AS avec_figi,
       ROUND(100.0 * COUNT(DISTINCT isin) FILTER (WHERE kind = 'data') / COUNT(DISTINCT isin), 2) AS pct_trouves
FROM read_parquet('data/samples/openfigi/mapping.parquet')
GROUP BY 1
HAVING COUNT(DISTINCT isin) >= 20
ORDER BY pct_trouves, isin DESC
LIMIT 25;
