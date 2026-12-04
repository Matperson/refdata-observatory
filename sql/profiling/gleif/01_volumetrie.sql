-- Question : combien de lignes et de clés distinctes dans chaque fichier ? L'écart avec le nombre
-- annoncé dans l'en-tête du fichier (RecordCount) est-il nul ?
-- Dimension : unicité, complétude

SELECT 'lei2' AS fichier, COUNT(*) AS lignes, COUNT(DISTINCT LEI) AS cles_distinctes,
       3516006 AS annonce_en_tete
FROM read_parquet('data/samples/gleif/lei2.parquet')
UNION ALL
SELECT 'rr', COUNT(*),
       COUNT(DISTINCT (Relationship_StartNode_NodeID, Relationship_EndNode_NodeID,
                       Relationship_RelationshipType)),
       681387
FROM read_parquet('data/samples/gleif/rr.parquet')
UNION ALL
SELECT 'repex', COUNT(*), COUNT(DISTINCT (LEI, ExceptionCategory)), 6355082
FROM read_parquet('data/samples/gleif/repex.parquet');

-- Entités distinctes touchées par chaque fichier
SELECT (SELECT COUNT(DISTINCT Relationship_StartNode_NodeID) FROM read_parquet('data/samples/gleif/rr.parquet')) AS rr_enfants_distincts,
       (SELECT COUNT(DISTINCT Relationship_EndNode_NodeID) FROM read_parquet('data/samples/gleif/rr.parquet'))   AS rr_parents_distincts,
       (SELECT COUNT(DISTINCT LEI) FROM read_parquet('data/samples/gleif/repex.parquet'))                           AS repex_lei_distincts;
