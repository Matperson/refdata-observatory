-- CFI de longueur différente de 6 - Répartition par première lettre
-- Dimension : validité, distribution
-- 1re lettre = catégorie ISO 10962 (E actions, D titres de dette, C fonds, O options, F contrats à terme...).

SELECT COUNT(*) FILTER (WHERE length(FinInstrmGnlAttrbts_ClssfctnTp) <> 6) AS cfi_longueur_differente_de_6
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true);

SELECT left(FinInstrmGnlAttrbts_ClssfctnTp, 1) AS categorie, COUNT(*) AS n,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true)
GROUP BY 1
ORDER BY n DESC;

-- 10 codes CFI les plus fréquents
SELECT FinInstrmGnlAttrbts_ClssfctnTp AS cfi, COUNT(*) AS n
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true)
GROUP BY 1
ORDER BY n DESC
LIMIT 10;
