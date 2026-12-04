-- Question : combien de LEI « ISSUED » ont une date de prochain renouvellement dépassée ?
-- Dimension : fraîcheur, cohérence
-- La date de référence est la date du fichier (2026-12-03)

SELECT Registration_RegistrationStatus AS statut_enregistrement,
       COUNT(*) AS lignes,
       COUNT(*) FILTER (WHERE TRY_CAST(Registration_NextRenewalDate AS DATE) < DATE '2026-12-03') AS renouvellement_depasse,
       COUNT(*) FILTER (WHERE Registration_NextRenewalDate IS NULL)                                AS sans_date_de_renouvellement
FROM read_parquet('data/samples/gleif/lei2.parquet')
GROUP BY 1
ORDER BY lignes DESC;

-- Ampleur du retard pour les LEI « ISSUED » (en jours)
SELECT COUNT(*) AS lei_issued_en_retard,
       MIN(date_diff('day', TRY_CAST(Registration_NextRenewalDate AS DATE), DATE '2026-12-03')) AS retard_min_jours,
       quantile_cont(date_diff('day', TRY_CAST(Registration_NextRenewalDate AS DATE), DATE '2026-12-03'), 0.5) AS retard_median_jours,
       MAX(date_diff('day', TRY_CAST(Registration_NextRenewalDate AS DATE), DATE '2026-12-03')) AS retard_max_jours
FROM read_parquet('data/samples/gleif/lei2.parquet')
WHERE Registration_RegistrationStatus = 'ISSUED'
  AND TRY_CAST(Registration_NextRenewalDate AS DATE) < DATE '2026-12-03';
