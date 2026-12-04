-- pourcentage de valeurs vides par colonne
-- Dimension : complétude

SELECT column_name, ROUND(100.0 * null_pct, 2) AS pct_vide
FROM (
    SELECT column_name, null_percentage / 100.0 AS null_pct
    FROM (SUMMARIZE SELECT * FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true))
)
ORDER BY pct_vide DESC, column_name;
