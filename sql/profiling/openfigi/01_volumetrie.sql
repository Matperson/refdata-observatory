-- Question : combien d'ISIN a-t-on interrogés, combien de lignes et de FIGI distincts a-t-on obtenus ?
-- Dimension : volumétrie
-- Une ligne par couple (ISIN, FIGI). Un ISIN sans réponse utile (warning ou error) a une ligne sans FIGI.

SELECT COUNT(*) AS lignes,
       COUNT(DISTINCT isin) AS isin_interroges,
       COUNT(figi) AS lignes_avec_figi,
       COUNT(DISTINCT figi) AS figi_distincts,
       MIN(requested_at) AS premiere_requete,
       MAX(requested_at) AS derniere_requete
FROM read_parquet('data/samples/openfigi/mapping.parquet');

SELECT kind AS genre_reponse,
       COUNT(DISTINCT isin) AS isin,
       ROUND(100.0 * COUNT(DISTINCT isin) / SUM(COUNT(DISTINCT isin)) OVER (), 2) AS pct_isin,
       COUNT(*) AS lignes
FROM read_parquet('data/samples/openfigi/mapping.parquet')
GROUP BY kind
ORDER BY isin DESC;
