-- Question : quel pourcentage de valeurs absentes par colonne, dans chacun des trois fichiers ?
-- Dimension : complétude
-- Une colonne absente du XML pour un enregistrement apparaît ici comme vide.
-- Attention, une valeur textuelle NULL (par exemple Entity_EntityStatus) n'est pas comptée ici.

SELECT 'lei2' AS fichier, column_name, ROUND(null_percentage, 2) AS pct_vide
FROM (SUMMARIZE SELECT * FROM read_parquet('data/samples/gleif/lei2.parquet'))
ORDER BY pct_vide DESC, column_name;

SELECT 'rr' AS fichier, column_name, ROUND(null_percentage, 2) AS pct_vide
FROM (SUMMARIZE SELECT * FROM read_parquet('data/samples/gleif/rr.parquet'))
ORDER BY pct_vide DESC, column_name;

SELECT 'repex' AS fichier, column_name, ROUND(null_percentage, 2) AS pct_vide
FROM (SUMMARIZE SELECT * FROM read_parquet('data/samples/gleif/repex.parquet'))
ORDER BY pct_vide DESC, column_name;
