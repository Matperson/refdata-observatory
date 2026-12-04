-- Questions : d'où viennent les anomalies repérées par les requêtes 01 à 09 ?
-- Dimension : unicité, validité, cohérence
-- Date de référence : 2026-12-03 (date du fichier).

-- 1. LEI présents plusieurs fois dans lei2 : combien, et avec quels statuts ?
SELECT COUNT(*) AS lei_en_doublon, COALESCE(SUM(n), 0) AS lignes_concernees
FROM (SELECT COUNT(*) AS n FROM read_parquet('data/samples/gleif/lei2.parquet') GROUP BY LEI HAVING COUNT(*) > 1);

SELECT LEI, COUNT(*) AS n,
       string_agg(DISTINCT Registration_RegistrationStatus, ',') AS statuts_enregistrement,
       string_agg(DISTINCT Entity_EntityStatus, ',')             AS statuts_entite
FROM read_parquet('data/samples/gleif/lei2.parquet') GROUP BY LEI HAVING COUNT(*) > 1 ORDER BY n DESC, LEI LIMIT 10;

-- 2. Dates de création avant 1900 ou après la date du fichier : lesquelles, combien de fois ?
SELECT d AS date_creation, COUNT(*) AS n
FROM (SELECT TRY_CAST(Entity_EntityCreationDate AS DATE) AS d FROM read_parquet('data/samples/gleif/lei2.parquet'))
WHERE d < DATE '1900-01-01' OR d > DATE '2026-12-03'
GROUP BY 1 ORDER BY n DESC, 1 LIMIT 15;

-- 3. Code pays XK (non ISO 3166-1 officiel) : combien de lignes ?
SELECT Entity_LegalAddress_Country AS pays, COUNT(*) AS lignes
FROM read_parquet('data/samples/gleif/lei2.parquet') WHERE Entity_LegalAddress_Country = 'XK' GROUP BY 1;

-- 4. Relations où l'enfant est son propre parent : par type et par statut
SELECT Relationship_RelationshipType AS type_relation, Relationship_RelationshipStatus AS statut_relation,
       COUNT(*) AS n
FROM read_parquet('data/samples/gleif/rr.parquet') WHERE Relationship_StartNode_NodeID = Relationship_EndNode_NodeID
GROUP BY 1, 2 ORDER BY n DESC;

-- 5. Relations en doublon : sont-ce des copies identiques ou des variantes (statut, période) ?
SELECT COUNT(*) AS groupes_en_doublon,
       COUNT(*) FILTER (WHERE nb_statuts = 1 AND nb_periodes = 1) AS groupes_sans_aucune_difference,
       COUNT(*) FILTER (WHERE nb_statuts > 1)                      AS groupes_avec_statuts_differents
FROM (SELECT COUNT(DISTINCT Relationship_RelationshipStatus) AS nb_statuts,
             COUNT(DISTINCT Relationship_RelationshipPeriods_RelationshipPeriod_StartDate) AS nb_periodes
      FROM read_parquet('data/samples/gleif/rr.parquet')
      GROUP BY Relationship_StartNode_NodeID, Relationship_EndNode_NodeID, Relationship_RelationshipType
      HAVING COUNT(*) > 1);

-- 6. Orphelins : l'enfant absent de lei2, et les 10 parents absents les plus utilisés
SELECT DISTINCT Relationship_StartNode_NodeID AS enfant_absent
FROM read_parquet('data/samples/gleif/rr.parquet') WHERE Relationship_StartNode_NodeID NOT IN (SELECT LEI FROM read_parquet('data/samples/gleif/lei2.parquet'));

SELECT Relationship_EndNode_NodeID AS parent_absent, COUNT(*) AS relations
FROM read_parquet('data/samples/gleif/rr.parquet') WHERE Relationship_EndNode_NodeID NOT IN (SELECT LEI FROM read_parquet('data/samples/gleif/lei2.parquet'))
GROUP BY 1 ORDER BY relations DESC, 1 LIMIT 10;

-- 7. LEI « LAPSED » dont le renouvellement n'est pas dépassé
SELECT COUNT(*) AS lapsed_non_depasses
FROM read_parquet('data/samples/gleif/lei2.parquet')
WHERE Registration_RegistrationStatus = 'LAPSED'
  AND TRY_CAST(Registration_NextRenewalDate AS DATE) >= DATE '2026-12-03';

-- 8. La contradiction « parent direct ET exception » (requête 09), en ne gardant que les relations actives
WITH directs AS (
    SELECT DISTINCT Relationship_StartNode_NodeID AS lei FROM read_parquet('data/samples/gleif/rr.parquet')
    WHERE Relationship_RelationshipType = 'IS_DIRECTLY_CONSOLIDATED_BY'
      AND Relationship_RelationshipStatus = 'ACTIVE'
),
exceptions AS (
    SELECT DISTINCT LEI AS lei FROM read_parquet('data/samples/gleif/repex.parquet')
    WHERE ExceptionCategory = 'DIRECT_ACCOUNTING_CONSOLIDATION_PARENT'
)
SELECT COUNT(*) AS entites,
       COUNT(*) FILTER (WHERE l.LEI IN (SELECT lei FROM directs))                    AS avec_parent_direct_actif,
       COUNT(*) FILTER (WHERE l.LEI IN (SELECT lei FROM directs)
                        AND l.LEI IN (SELECT lei FROM exceptions))                   AS parent_actif_ET_exception,
       COUNT(*) FILTER (WHERE l.LEI NOT IN (SELECT lei FROM directs)
                        AND l.LEI NOT IN (SELECT lei FROM exceptions))               AS sans_parent_actif_sans_exception
FROM read_parquet('data/samples/gleif/lei2.parquet') l;

-- 9. Relations en doublon : combien de groupes sont formés de lignes strictement identiques ?
-- (vérification complète de toutes les colonnes, le bloc 5 compare seulement statut et date de début)
SELECT COUNT(*) AS groupes_en_doublon,
       COUNT(*) FILTER (WHERE nb_versions = 1) AS groupes_de_lignes_strictement_identiques
FROM (SELECT COUNT(DISTINCT t) AS nb_versions
      FROM read_parquet('data/samples/gleif/rr.parquet') t
      GROUP BY t.Relationship_StartNode_NodeID, t.Relationship_EndNode_NodeID,
               t.Relationship_RelationshipType
      HAVING COUNT(*) > 1);

-- 10. LEI de test ou factices parmi les parents absents de lei2
SELECT Relationship_EndNode_NodeID AS parent, COUNT(*) AS relations
FROM read_parquet('data/samples/gleif/rr.parquet')
WHERE Relationship_EndNode_NodeID LIKE '%TEST%' OR Relationship_EndNode_NodeID LIKE '00000000000000000000'
GROUP BY 1 ORDER BY relations DESC;
