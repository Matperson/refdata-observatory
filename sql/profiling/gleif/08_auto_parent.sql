-- Question : relations où l'enfant est son propre parent ? doublons de relation ?
-- Dimension : unicité, validité

SELECT COUNT(*) AS lignes,
       COUNT(*) FILTER (WHERE Relationship_StartNode_NodeID = Relationship_EndNode_NodeID) AS auto_parent
FROM read_parquet('data/samples/gleif/rr.parquet');

-- Relations présentes plusieurs fois (même enfant, même parent, même type)
SELECT COUNT(*) AS groupes_en_doublon, COALESCE(SUM(n), 0) AS lignes_concernees
FROM (SELECT COUNT(*) AS n FROM read_parquet('data/samples/gleif/rr.parquet')
      GROUP BY Relationship_StartNode_NodeID, Relationship_EndNode_NodeID, Relationship_RelationshipType
      HAVING COUNT(*) > 1);

SELECT Relationship_StartNode_NodeID AS enfant, Relationship_EndNode_NodeID AS parent,
       Relationship_RelationshipType AS type, COUNT(*) AS n
FROM read_parquet('data/samples/gleif/rr.parquet')
GROUP BY 1, 2, 3 HAVING COUNT(*) > 1
ORDER BY n DESC, enfant LIMIT 20;
