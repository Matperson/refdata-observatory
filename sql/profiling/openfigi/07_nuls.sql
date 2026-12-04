-- Question : quel pourcentage de valeurs absentes par colonne, et quelles valeurs textuelles cachent une absence ?
-- Dimension : complétude
-- Seules les lignes avec un FIGI sont comptées (un ISIN sans réponse n'a aucun champ). Un texte comme NULL ou une chaîne vide n'est pas un vrai NULL : le second bloc les compte à part.

SELECT column_name, ROUND(null_percentage, 2) AS pct_vide
FROM (SUMMARIZE SELECT * EXCLUDE (isin, kind, message, requested_at)
      FROM read_parquet('data/samples/openfigi/mapping.parquet') WHERE kind = 'data')
ORDER BY pct_vide DESC, column_name;

SELECT colonne,
       COUNT(*) FILTER (WHERE trim(valeur) = '') AS chaines_vides,
       COUNT(*) FILTER (WHERE upper(trim(valeur)) IN ('NULL', 'N/A', 'NA', 'NONE', '-')) AS textes_sentinelles,
       COUNT(*) FILTER (WHERE valeur <> trim(valeur)) AS espaces_en_bordure
FROM (UNPIVOT (SELECT * EXCLUDE (isin, kind, message, requested_at)
               FROM read_parquet('data/samples/openfigi/mapping.parquet') WHERE kind = 'data')
      ON COLUMNS(*) INTO NAME colonne VALUE valeur)
GROUP BY colonne
ORDER BY chaines_vides + textes_sentinelles + espaces_en_bordure DESC, colonne;
