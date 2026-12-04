-- espaces en trop, casse, caractères étranges dans le nom complet
-- Dimension : validité

SELECT
    COUNT(*) FILTER (WHERE FinInstrmGnlAttrbts_FullNm IS NULL OR trim(FinInstrmGnlAttrbts_FullNm) = '') AS nom_vide,
    COUNT(*) FILTER (WHERE FinInstrmGnlAttrbts_FullNm <> trim(FinInstrmGnlAttrbts_FullNm))               AS espaces_debut_fin,
    COUNT(*) FILTER (WHERE FinInstrmGnlAttrbts_FullNm LIKE '%  %')                                       AS doubles_espaces,
    COUNT(*) FILTER (WHERE FinInstrmGnlAttrbts_FullNm = upper(FinInstrmGnlAttrbts_FullNm)
                           AND FinInstrmGnlAttrbts_FullNm ~ '[A-Z]')                                     AS tout_en_majuscules,
    COUNT(*) FILTER (WHERE FinInstrmGnlAttrbts_FullNm ~ '[^\x20-\x7E]')                                  AS caracteres_hors_ascii
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true);

-- Exemples de caractères hors ASCII
SELECT FinInstrmGnlAttrbts_Id AS isin, FinInstrmGnlAttrbts_FullNm AS nom
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true)
WHERE FinInstrmGnlAttrbts_FullNm ~ '[^\x20-\x7E]'
LIMIT 10;
