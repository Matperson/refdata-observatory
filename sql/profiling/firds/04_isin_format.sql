-- ISIN de longueur différente de 12, caractères interdits, motif non respecté
-- Dimension : validité
-- La clé de contrôle (dernier chiffre) est vérifiée par scripts/check_identifiers.py.

SELECT
    COUNT(*) FILTER (WHERE length(FinInstrmGnlAttrbts_Id) <> 12)                      AS longueur_differente_de_12,
    COUNT(*) FILTER (WHERE FinInstrmGnlAttrbts_Id !~ '^[A-Z0-9]*$')                   AS caracteres_interdits,
    COUNT(*) FILTER (WHERE NOT regexp_full_match(
        FinInstrmGnlAttrbts_Id, '^[A-Z]{2}[A-Z0-9]{9}[0-9]$'))                      AS motif_non_respecte
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true);

-- Exemples
SELECT FinInstrmGnlAttrbts_Id AS isin
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true)
WHERE NOT regexp_full_match(FinInstrmGnlAttrbts_Id, '^[A-Z]{2}[A-Z0-9]{9}[0-9]$')
LIMIT 10;
