-- Question : combien d'enfants et de parents de rr, de LEI de repex, sont absents de lei2 ?
-- Dimension : cohérence entre fichiers
-- Un parent absent de lei2 est normal s'il n'est pas un LEI (voir type_parent dans la requête 03).

WITH connus AS (SELECT DISTINCT LEI FROM read_parquet('data/samples/gleif/lei2.parquet'))
SELECT
  (SELECT COUNT(DISTINCT Relationship_StartNode_NodeID) FROM read_parquet('data/samples/gleif/rr.parquet')
     WHERE Relationship_StartNode_NodeID NOT IN (SELECT LEI FROM connus)) AS enfants_absents_de_lei2,
  (SELECT COUNT(DISTINCT Relationship_StartNode_NodeID) FROM read_parquet('data/samples/gleif/rr.parquet'))          AS enfants_distincts,
  (SELECT COUNT(DISTINCT Relationship_EndNode_NodeID) FROM read_parquet('data/samples/gleif/rr.parquet')
     WHERE Relationship_EndNode_NodeID NOT IN (SELECT LEI FROM connus))   AS parents_absents_de_lei2,
  (SELECT COUNT(DISTINCT Relationship_EndNode_NodeID) FROM read_parquet('data/samples/gleif/rr.parquet'))            AS parents_distincts,
  (SELECT COUNT(DISTINCT LEI) FROM read_parquet('data/samples/gleif/repex.parquet') WHERE LEI NOT IN (SELECT LEI FROM connus)) AS repex_absents_de_lei2,
  (SELECT COUNT(DISTINCT LEI) FROM read_parquet('data/samples/gleif/repex.parquet'))                                    AS repex_distincts;

-- Parents absents de lei2, selon le type de nœud
SELECT Relationship_EndNode_NodeIDType AS type_parent, COUNT(DISTINCT Relationship_EndNode_NodeID) AS parents_absents
FROM read_parquet('data/samples/gleif/rr.parquet')
WHERE Relationship_EndNode_NodeID NOT IN (SELECT LEI FROM read_parquet('data/samples/gleif/lei2.parquet'))
GROUP BY 1 ORDER BY parents_absents DESC;
