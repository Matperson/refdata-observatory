-- formats mixtes -  dates dans le futur - dates incohérentes entre elles
-- Dimension : validité, cohérence
-- Colonnes utilisées : demande d'admission (ReqForAdmssnDt), première négociation (FrstTradDt),
-- fin de négociation (TermntnDt) et début de la période de publication (PblctnPrd_FrDt).
-- Les formats mixtes se repèrent avec premiere_neg_illisible (valeur présente mais non convertible).

SELECT
    COUNT(*) FILTER (WHERE TradgVnRltdAttrbts_FrstTradDt IS NULL)                          AS premiere_neg_vide,
    COUNT(*) FILTER (WHERE TRY_CAST(TradgVnRltdAttrbts_FrstTradDt AS TIMESTAMPTZ) IS NULL
                     AND TradgVnRltdAttrbts_FrstTradDt IS NOT NULL)                        AS premiere_neg_illisible,
    COUNT(*) FILTER (WHERE TRY_CAST(TradgVnRltdAttrbts_FrstTradDt AS TIMESTAMPTZ) > now()) AS premiere_neg_future,
    COUNT(*) FILTER (WHERE TRY_CAST(TradgVnRltdAttrbts_FrstTradDt AS DATE) < DATE '1970-01-01') AS premiere_neg_avant_1970,
    COUNT(*) FILTER (WHERE TRY_CAST(TechAttrbts_PblctnPrd_FrDt AS DATE) > current_date)    AS publication_future,
    COUNT(*) FILTER (WHERE TRY_CAST(TradgVnRltdAttrbts_FrstTradDt AS DATE)
                           > TRY_CAST(TechAttrbts_PblctnPrd_FrDt AS DATE))                 AS premiere_neg_apres_debut_publication
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true);

-- Étendue des dates
SELECT
    MIN(TRY_CAST(TradgVnRltdAttrbts_FrstTradDt AS TIMESTAMPTZ)) AS premiere_neg_min,
    MAX(TRY_CAST(TradgVnRltdAttrbts_FrstTradDt AS TIMESTAMPTZ)) AS premiere_neg_max,
    MIN(TRY_CAST(TechAttrbts_PblctnPrd_FrDt AS DATE))           AS publication_min,
    MAX(TRY_CAST(TechAttrbts_PblctnPrd_FrDt AS DATE))           AS publication_max
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true);

-- Cohérence du cycle de vie : demande d'admission <= première négociation <= fin de négociation
SELECT
    COUNT(*) FILTER (WHERE TradgVnRltdAttrbts_TermntnDt IS NOT NULL)                      AS avec_date_de_fin,
    COUNT(*) FILTER (WHERE TRY_CAST(TradgVnRltdAttrbts_TermntnDt AS DATE)
                           < TRY_CAST(TradgVnRltdAttrbts_ReqForAdmssnDt AS DATE))         AS fin_avant_demande_admission,
    COUNT(*) FILTER (WHERE TRY_CAST(TradgVnRltdAttrbts_TermntnDt AS DATE)
                           < TRY_CAST(TradgVnRltdAttrbts_FrstTradDt AS DATE))             AS fin_avant_premiere_negociation,
    COUNT(*) FILTER (WHERE TRY_CAST(TradgVnRltdAttrbts_FrstTradDt AS DATE)
                           < TRY_CAST(TradgVnRltdAttrbts_ReqForAdmssnDt AS DATE))         AS premiere_neg_avant_demande_admission,
    COUNT(*) FILTER (WHERE TRY_CAST(TradgVnRltdAttrbts_TermntnDt AS DATE) < current_date) AS deja_termines
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true);
