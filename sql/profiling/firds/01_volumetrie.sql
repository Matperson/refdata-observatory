-- contrôle : lignes, ISIN distincts, couples (ISIN, MIC) distincts
-- Dimension : unicité
-- just profile sql/profiling/firds/01_volumetrie.sql

SELECT
    COUNT(*)                                                        AS lignes,
    COUNT(DISTINCT FinInstrmGnlAttrbts_Id)                          AS isin_distincts,
    COUNT(DISTINCT (FinInstrmGnlAttrbts_Id, TradgVnRltdAttrbts_Id)) AS couples_isin_mic_distincts,
    COUNT(DISTINCT Issr)                                            AS emetteurs_distincts
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true);
