-- Question : quel est le grain de FIRDS, et un ISIN garde-t-il les mêmes attributs d'un lieu de négociation à l'autre ?
-- Dimension : unicité et cohérence interne
-- Une ligne de FIRDS est un couple instrument et lieu de négociation. Si les attributs d'un ISIN changent d'un lieu à l'autre, une jointure faite sur l'ISIN doit choisir une valeur.

SELECT COUNT(*) AS lignes,
       COUNT(DISTINCT FinInstrmGnlAttrbts_Id) AS isin_distincts,
       COUNT(DISTINCT (FinInstrmGnlAttrbts_Id, TradgVnRltdAttrbts_Id)) AS couples_isin_lieu,
       COUNT(*) - COUNT(DISTINCT (FinInstrmGnlAttrbts_Id, TradgVnRltdAttrbts_Id)) AS lignes_en_trop_au_grain_isin_lieu
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true);

WITH par_isin AS (
    SELECT FinInstrmGnlAttrbts_Id AS isin, COUNT(DISTINCT TradgVnRltdAttrbts_Id) AS lieux
    FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true)
    GROUP BY 1
)
SELECT CASE WHEN lieux = 1 THEN '1 lieu' WHEN lieux = 2 THEN '2 lieux'
            WHEN lieux <= 5 THEN '3 à 5 lieux' ELSE '6 lieux ou plus' END AS lieux_par_isin,
       COUNT(*) AS isin,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS part_pct
FROM par_isin
GROUP BY 1
ORDER BY MIN(lieux);

WITH par_isin AS (
    SELECT FinInstrmGnlAttrbts_Id AS isin,
           COUNT(DISTINCT coalesce(Issr, '<vide>')) AS n_emetteurs,
           COUNT(DISTINCT coalesce(FinInstrmGnlAttrbts_NtnlCcy, '<vide>')) AS n_devises,
           COUNT(DISTINCT coalesce(FinInstrmGnlAttrbts_ClssfctnTp, '<vide>')) AS n_cfi,
           COUNT(DISTINCT coalesce(FinInstrmGnlAttrbts_FullNm, '<vide>')) AS n_noms
    FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true)
    GROUP BY 1
)
SELECT COUNT(*) AS isin,
       COUNT(*) FILTER (WHERE n_emetteurs > 1) AS isin_a_plusieurs_emetteurs,
       COUNT(*) FILTER (WHERE n_devises > 1) AS isin_a_plusieurs_devises,
       COUNT(*) FILTER (WHERE n_cfi > 1) AS isin_a_plusieurs_cfi,
       COUNT(*) FILTER (WHERE n_noms > 1) AS isin_a_plusieurs_noms
FROM par_isin;

WITH par_isin AS (
    SELECT FinInstrmGnlAttrbts_Id AS isin,
           COUNT(*) FILTER (WHERE Issr IS NOT NULL AND trim(Issr) <> '') AS lignes_avec_emetteur,
           COUNT(*) AS lignes
    FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true)
    GROUP BY 1
)
SELECT COUNT(*) AS isin,
       COUNT(*) FILTER (WHERE lignes_avec_emetteur = 0) AS isin_sans_emetteur,
       COUNT(*) FILTER (WHERE lignes_avec_emetteur > 0 AND lignes_avec_emetteur < lignes) AS isin_emetteur_partiel,
       ROUND(100.0 * COUNT(*) FILTER (WHERE lignes_avec_emetteur = 0) / COUNT(*), 2) AS part_sans_emetteur_pct
FROM par_isin;
