-- LEI émetteur vides, de longueur différente de 20, hors motif
-- Dimension : complétude, validité
-- La clé de contrôle MOD 97-10 est vérifiée par scripts/check_identifiers.py.

SELECT
    COUNT(*)                                                          AS lignes,
    COUNT(*) FILTER (WHERE Issr IS NULL OR trim(Issr) = '')           AS lei_vide,
    COUNT(*) FILTER (WHERE Issr IS NOT NULL AND length(Issr) <> 20)   AS longueur_differente_de_20,
    COUNT(*) FILTER (WHERE Issr IS NOT NULL
                     AND NOT regexp_full_match(Issr, '^[A-Z0-9]{18}[0-9]{2}$')) AS motif_non_respecte
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true);
