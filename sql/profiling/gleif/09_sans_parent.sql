-- Question : parmi les entités de lei2, combien n'ont pas de parent direct ? parmi elles, combien
-- ont une exception de déclaration (repex), combien n'en ont aucune ?
-- Dimension : complétude
-- On ne s'intéresse ici qu'aux relations de consolidation directe, d'après les valeurs observées :
-- type de relation 'IS_DIRECTLY_CONSOLIDATED_BY' (rr) et catégorie d'exception
-- 'DIRECT_ACCOUNTING_CONSOLIDATION_PARENT' (repex). Les autres types sont listés dans la requête 02.

WITH directs AS (
    SELECT DISTINCT Relationship_StartNode_NodeID AS lei FROM read_parquet('data/samples/gleif/rr.parquet')
    WHERE Relationship_RelationshipType = 'IS_DIRECTLY_CONSOLIDATED_BY'
),
exceptions AS (
    SELECT DISTINCT LEI AS lei FROM read_parquet('data/samples/gleif/repex.parquet')
    WHERE ExceptionCategory = 'DIRECT_ACCOUNTING_CONSOLIDATION_PARENT'
)
SELECT COUNT(*)                                                                 AS entites,
       COUNT(*) FILTER (WHERE l.LEI IN (SELECT lei FROM directs))               AS avec_parent_direct,
       COUNT(*) FILTER (WHERE l.LEI NOT IN (SELECT lei FROM directs)
                        AND l.LEI IN (SELECT lei FROM exceptions))              AS sans_parent_avec_exception,
       COUNT(*) FILTER (WHERE l.LEI NOT IN (SELECT lei FROM directs)
                        AND l.LEI NOT IN (SELECT lei FROM exceptions))          AS sans_parent_sans_exception,
       COUNT(*) FILTER (WHERE l.LEI IN (SELECT lei FROM directs)
                        AND l.LEI IN (SELECT lei FROM exceptions))              AS parent_ET_exception_contradiction
FROM read_parquet('data/samples/gleif/lei2.parquet') l;
