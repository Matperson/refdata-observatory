-- Question : dates incohérentes entre elles, dans le futur, ou illisibles ?
-- Dimension : cohérence, validité
-- Date de référence : 2026-12-03 (date du fichier).

SELECT COUNT(*) AS lignes,
       COUNT(*) FILTER (WHERE Entity_EntityCreationDate IS NOT NULL
                        AND TRY_CAST(Entity_EntityCreationDate AS DATE) IS NULL)                     AS creation_illisible,
       COUNT(*) FILTER (WHERE TRY_CAST(Entity_EntityCreationDate AS DATE) > DATE '2026-12-03')       AS creation_future,
       COUNT(*) FILTER (WHERE TRY_CAST(Registration_InitialRegistrationDate AS DATE) > DATE '2026-12-03') AS premiere_inscription_future,
       COUNT(*) FILTER (WHERE TRY_CAST(Registration_LastUpdateDate AS DATE) > DATE '2026-12-03')     AS mise_a_jour_future,
       COUNT(*) FILTER (WHERE TRY_CAST(Registration_InitialRegistrationDate AS DATE)
                              > TRY_CAST(Registration_LastUpdateDate AS DATE))                       AS inscription_apres_mise_a_jour,
       COUNT(*) FILTER (WHERE TRY_CAST(Entity_EntityCreationDate AS DATE)
                              > TRY_CAST(Registration_LastUpdateDate AS DATE))                       AS creation_apres_mise_a_jour,
       COUNT(*) FILTER (WHERE TRY_CAST(Registration_NextRenewalDate AS DATE)
                              < TRY_CAST(Registration_InitialRegistrationDate AS DATE))              AS renouvellement_avant_inscription
FROM read_parquet('data/samples/gleif/lei2.parquet');

-- Étendue des dates
SELECT MIN(TRY_CAST(Entity_EntityCreationDate AS DATE))         AS creation_min,
       MAX(TRY_CAST(Entity_EntityCreationDate AS DATE))         AS creation_max,
       MIN(TRY_CAST(Registration_InitialRegistrationDate AS DATE)) AS inscription_min,
       MAX(TRY_CAST(Registration_LastUpdateDate AS DATE))       AS mise_a_jour_max
FROM read_parquet('data/samples/gleif/lei2.parquet');
