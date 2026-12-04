-- Question : un couple (ISIN, FIGI) est-il unique, et un FIGI peut-il correspondre à plusieurs ISIN ?
-- Dimension : unicité
-- Les copies strictement identiques sont comptées avec COUNT(DISTINCT t) sur la ligne entière.

SELECT COUNT(*) AS lignes_avec_figi,
       COUNT(DISTINCT (t.isin, t.figi)) AS couples_distincts,
       COUNT(*) - COUNT(DISTINCT (t.isin, t.figi)) AS couples_en_trop,
       COUNT(DISTINCT t) AS lignes_distinctes,
       COUNT(*) - COUNT(DISTINCT t) AS copies_strictement_identiques
FROM read_parquet('data/samples/openfigi/mapping.parquet') t
WHERE t.figi IS NOT NULL;

SELECT nb_isin AS isin_par_figi, COUNT(*) AS figi
FROM (
    SELECT figi, COUNT(DISTINCT isin) AS nb_isin
    FROM read_parquet('data/samples/openfigi/mapping.parquet')
    WHERE figi IS NOT NULL
    GROUP BY figi
)
GROUP BY 1
ORDER BY 1;
