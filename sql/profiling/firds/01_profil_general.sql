-- Profil général de FIRDS (fichier Parquet produit par scripts/firds_xml_to_parquet.py)
-- À lancer depuis la racine du dépôt : just profile sql/profiling/firds/01_profil_general.sql

-- 1. Volume et clé (grain attendu : un instrument sur un lieu de négociation)
SELECT
    COUNT(*)                                                        AS lignes,
    COUNT(DISTINCT FinInstrmGnlAttrbts_Id)                          AS isin_distincts,
    COUNT(DISTINCT (FinInstrmGnlAttrbts_Id, TradgVnRltdAttrbts_Id)) AS couples_isin_mic_distincts
FROM 'data/samples/firds/*.parquet';

-- 2. Doublons sur la clé (ISIN, MIC) : attendu 0 ligne
SELECT FinInstrmGnlAttrbts_Id AS isin, TradgVnRltdAttrbts_Id AS mic, COUNT(*) AS n
FROM 'data/samples/firds/*.parquet'
GROUP BY 1, 2
HAVING COUNT(*) > 1
ORDER BY n DESC
LIMIT 20;

-- 3. Complétude : part de valeurs manquantes sur les champs du contrat
SELECT
    ROUND(100.0 * COUNT(*) FILTER (WHERE FinInstrmGnlAttrbts_Id IS NULL)         / COUNT(*), 2) AS pct_isin_nul,
    ROUND(100.0 * COUNT(*) FILTER (WHERE TradgVnRltdAttrbts_Id IS NULL)          / COUNT(*), 2) AS pct_mic_nul,
    ROUND(100.0 * COUNT(*) FILTER (WHERE FinInstrmGnlAttrbts_ClssfctnTp IS NULL) / COUNT(*), 2) AS pct_cfi_nul,
    ROUND(100.0 * COUNT(*) FILTER (WHERE Issr IS NULL)                           / COUNT(*), 2) AS pct_emetteur_nul,
    ROUND(100.0 * COUNT(*) FILTER (WHERE TradgVnRltdAttrbts_FrstTradDt IS NULL)  / COUNT(*), 2) AS pct_date_nul
FROM 'data/samples/firds/*.parquet';

-- 4. Validité : ISIN hors motif, CFI hors motif, LEI hors longueur 20
SELECT
    COUNT(*) FILTER (WHERE NOT regexp_full_match(FinInstrmGnlAttrbts_Id, '^[A-Z]{2}[A-Z0-9]{9}[0-9]$')) AS isin_hors_motif,
    COUNT(*) FILTER (WHERE NOT regexp_full_match(FinInstrmGnlAttrbts_ClssfctnTp, '^[A-Z]{6}$'))         AS cfi_hors_motif,
    COUNT(*) FILTER (WHERE Issr IS NOT NULL AND length(Issr) <> 20)                                      AS lei_hors_longueur
FROM 'data/samples/firds/*.parquet';

-- 5. Distribution : catégorie d'instrument (1re lettre du CFI)
SELECT left(FinInstrmGnlAttrbts_ClssfctnTp, 1) AS categorie_cfi, COUNT(*) AS n
FROM 'data/samples/firds/*.parquet'
GROUP BY 1
ORDER BY n DESC;

-- 6. Distribution : 10 lieux de négociation les plus fréquents
SELECT TradgVnRltdAttrbts_Id AS mic, COUNT(*) AS n
FROM 'data/samples/firds/*.parquet'
GROUP BY 1
ORDER BY n DESC
LIMIT 10;

-- 7. Extrêmes : première et dernière date de négociation
SELECT
    MIN(TRY_CAST(TradgVnRltdAttrbts_FrstTradDt AS TIMESTAMPTZ)) AS premiere_date,
    MAX(TRY_CAST(TradgVnRltdAttrbts_FrstTradDt AS TIMESTAMPTZ)) AS derniere_date
FROM 'data/samples/firds/*.parquet';
