-- Question : quelle part des émetteurs de FIRDS existe dans GLEIF, avec quel statut, et la jointure multiplie-t-elle les lignes ?
-- Dimension : cohérence entre sources
-- Clé de jointure : le LEI de l'émetteur de FIRDS (Issr) contre le LEI de GLEIF. Le grain de FIRDS est un couple instrument et lieu, celui de lei2 devrait être un LEI : on compare les comptages avant et après la jointure pour détecter un fan-out.

SELECT COUNT(*) AS lignes_lei2,
       COUNT(DISTINCT LEI) AS lei_distincts,
       COUNT(*) - COUNT(DISTINCT LEI) AS lignes_en_trop,
       COUNT(*) FILTER (WHERE LEI IS NULL OR trim(LEI) = '') AS lei_vides
FROM read_parquet('data/samples/gleif/lei2.parquet');

WITH base AS (
    SELECT FinInstrmGnlAttrbts_Id AS isin, Issr
    FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true)
),
isin_emetteur AS (
    SELECT DISTINCT isin, Issr FROM base WHERE Issr IS NOT NULL AND trim(Issr) <> ''
),
lei AS (SELECT DISTINCT LEI FROM read_parquet('data/samples/gleif/lei2.parquet'))
SELECT (SELECT COUNT(DISTINCT isin) FROM base) AS isin_firds,
       COUNT(DISTINCT ie.isin) AS isin_avec_emetteur,
       COUNT(DISTINCT ie.Issr) AS emetteurs_distincts,
       COUNT(DISTINCT ie.Issr) FILTER (WHERE l.LEI IS NOT NULL) AS emetteurs_trouves_dans_gleif,
       COUNT(DISTINCT ie.isin) FILTER (WHERE l.LEI IS NOT NULL) AS isin_dont_l_emetteur_est_trouve,
       ROUND(100.0 * COUNT(DISTINCT ie.Issr) FILTER (WHERE l.LEI IS NOT NULL) / COUNT(DISTINCT ie.Issr), 2)
           AS taux_emetteurs_trouves_pct,
       ROUND(100.0 * COUNT(DISTINCT ie.isin) FILTER (WHERE l.LEI IS NOT NULL) / COUNT(DISTINCT ie.isin), 2)
           AS taux_isin_dont_l_emetteur_est_trouve_pct
FROM isin_emetteur ie LEFT JOIN lei l ON l.LEI = ie.Issr;

SELECT (SELECT COUNT(*) FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true)) AS lignes_firds_avant,
       COUNT(*) AS lignes_apres_jointure_lei2,
       COUNT(*) - (SELECT COUNT(*) FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true)) AS difference
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true) f
LEFT JOIN read_parquet('data/samples/gleif/lei2.parquet') g ON g.LEI = f.Issr;

WITH emetteurs AS (
    SELECT DISTINCT Issr FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true)
    WHERE Issr IS NOT NULL AND trim(Issr) <> ''
),
gleif AS (
    SELECT LEI, Entity_EntityStatus AS statut_entite, Registration_RegistrationStatus AS statut_enregistrement,
           COUNT(*) OVER (PARTITION BY LEI) AS lignes_du_lei
    FROM read_parquet('data/samples/gleif/lei2.parquet')
)
SELECT coalesce(CASE WHEN g.lignes_du_lei > 1 THEN '(LEI sur plusieurs lignes de GLEIF)' ELSE g.statut_enregistrement END,
                '(émetteur absent de GLEIF)') AS statut_enregistrement_gleif,
       coalesce(CASE WHEN g.lignes_du_lei > 1 THEN '(LEI sur plusieurs lignes de GLEIF)' ELSE g.statut_entite END,
                CASE WHEN g.LEI IS NULL THEN '(émetteur absent de GLEIF)' ELSE '(vide)' END) AS statut_entite_gleif,
       COUNT(DISTINCT e.Issr) AS emetteurs
FROM emetteurs e LEFT JOIN gleif g ON g.LEI = e.Issr
GROUP BY ALL
ORDER BY emetteurs DESC;

WITH emetteurs AS (
    SELECT Issr, COUNT(DISTINCT FinInstrmGnlAttrbts_Id) AS isin
    FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true)
    WHERE Issr IS NOT NULL AND trim(Issr) <> ''
    GROUP BY 1
)
SELECT e.Issr AS lei_emetteur, length(e.Issr) AS longueur, e.isin
FROM emetteurs e
WHERE e.Issr NOT IN (SELECT LEI FROM read_parquet('data/samples/gleif/lei2.parquet'))
ORDER BY e.isin DESC, e.Issr
LIMIT 15;
