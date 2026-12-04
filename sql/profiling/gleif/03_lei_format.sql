-- Question : LEI de longueur différente de 20 ou hors motif (18 alphanumériques + 2 chiffres) ?
-- Dimension : validité
-- La clé de contrôle (MOD 97-10) est vérifiée à part

SELECT 'lei2.LEI' AS colonne, COUNT(*) AS lignes,
       COUNT(*) FILTER (WHERE LEI IS NULL OR length(LEI) <> 20) AS longueur_differente_de_20,
       COUNT(*) FILTER (WHERE LEI IS NOT NULL
                        AND NOT regexp_full_match(LEI, '^[A-Z0-9]{18}[0-9]{2}$')) AS motif_non_respecte
FROM read_parquet('data/samples/gleif/lei2.parquet')
UNION ALL
SELECT 'rr.enfant', COUNT(*),
       COUNT(*) FILTER (WHERE length(Relationship_StartNode_NodeID) <> 20),
       COUNT(*) FILTER (WHERE NOT regexp_full_match(Relationship_StartNode_NodeID, '^[A-Z0-9]{18}[0-9]{2}$'))
FROM read_parquet('data/samples/gleif/rr.parquet')
UNION ALL
SELECT 'rr.parent', COUNT(*),
       COUNT(*) FILTER (WHERE length(Relationship_EndNode_NodeID) <> 20),
       COUNT(*) FILTER (WHERE NOT regexp_full_match(Relationship_EndNode_NodeID, '^[A-Z0-9]{18}[0-9]{2}$'))
FROM read_parquet('data/samples/gleif/rr.parquet')
UNION ALL
SELECT 'repex.LEI', COUNT(*),
       COUNT(*) FILTER (WHERE length(LEI) <> 20),
       COUNT(*) FILTER (WHERE NOT regexp_full_match(LEI, '^[A-Z0-9]{18}[0-9]{2}$'))
FROM read_parquet('data/samples/gleif/repex.parquet');

-- Types de nœud dans rr (un parent n'est pas toujours un LEI)
SELECT Relationship_StartNode_NodeIDType AS type_enfant, Relationship_EndNode_NodeIDType AS type_parent,
       COUNT(*) AS n
FROM read_parquet('data/samples/gleif/rr.parquet') GROUP BY 1, 2 ORDER BY n DESC;
