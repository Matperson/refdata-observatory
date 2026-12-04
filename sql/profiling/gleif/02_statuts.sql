-- Question : quelle est la répartition des statuts d'entité, d'enregistrement et de relation ?
-- Dimension : distribution

SELECT Entity_EntityStatus AS statut_entite, Registration_RegistrationStatus AS statut_enregistrement,
       COUNT(*) AS n, ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct
FROM read_parquet('data/samples/gleif/lei2.parquet') GROUP BY 1, 2 ORDER BY n DESC;

SELECT Relationship_RelationshipType AS type_relation, Relationship_RelationshipStatus AS statut_relation,
       Registration_RegistrationStatus AS statut_enregistrement, COUNT(*) AS n
FROM read_parquet('data/samples/gleif/rr.parquet') GROUP BY 1, 2, 3 ORDER BY n DESC;

SELECT ExceptionCategory AS categorie, ExceptionReason AS raison, COUNT(*) AS n
FROM read_parquet('data/samples/gleif/repex.parquet') GROUP BY 1, 2 ORDER BY n DESC;
