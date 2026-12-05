-- Question : combien de jours, de devises et de taux contient chaque fichier ?
-- Dimension : volumétrie
-- Les trois fichiers décrivent les mêmes taux. Le CSV écrit N/A pour un taux absent, le XML omet la devise.

SELECT source,
       COUNT(*) AS lignes,
       COUNT(DISTINCT date) AS jours,
       COUNT(DISTINCT currency) AS devises,
       MIN(date) AS premier_jour,
       MAX(date) AS dernier_jour,
       COUNT(*) FILTER (WHERE rate_raw = 'N/A') AS taux_n_a,
       COUNT(*) FILTER (WHERE rate_raw IS NULL) AS taux_null,
       COUNT(*) FILTER (WHERE rate_raw <> 'N/A') AS taux_renseignes
FROM read_parquet('data/samples/ecb/*_long.parquet')
GROUP BY source
ORDER BY source;
