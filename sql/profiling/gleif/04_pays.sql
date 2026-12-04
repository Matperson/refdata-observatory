-- Question : répartition par pays, pays vides ou de forme inattendue ?
-- Dimension : complétude, validité
-- Ce contrôle vérifie la FORME (2 lettres). L'appartenance à la liste ISO 3166 se vérifie en
-- comparant la liste des codes distincts (dernier bloc) à la liste officielle.

SELECT COUNT(*) AS lignes,
       COUNT(*) FILTER (WHERE Entity_LegalAddress_Country IS NULL
                           OR trim(Entity_LegalAddress_Country) = '')                        AS pays_vide,
       COUNT(*) FILTER (WHERE Entity_LegalAddress_Country IS NOT NULL
                        AND NOT regexp_full_match(Entity_LegalAddress_Country, '^[A-Z]{2}$'))  AS pays_forme_inattendue,
       COUNT(DISTINCT Entity_LegalAddress_Country)                                           AS pays_distincts
FROM read_parquet('data/samples/gleif/lei2.parquet');

SELECT Entity_LegalAddress_Country AS pays, COUNT(*) AS n,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct
FROM read_parquet('data/samples/gleif/lei2.parquet') GROUP BY 1 ORDER BY n DESC LIMIT 15;

-- Juridiction : forme attendue = pays (NG) ou pays-région (US-DE)
SELECT COUNT(*) FILTER (WHERE Entity_LegalJurisdiction IS NULL) AS juridiction_vide,
       COUNT(*) FILTER (WHERE Entity_LegalJurisdiction IS NOT NULL
         AND NOT regexp_full_match(Entity_LegalJurisdiction, '^[A-Z]{2}(-[A-Z0-9]{1,3})?$')) AS juridiction_forme_inattendue
FROM read_parquet('data/samples/gleif/lei2.parquet');

-- Tous les codes pays distincts (à comparer à ISO 3166)
SELECT string_agg(DISTINCT Entity_LegalAddress_Country, ' ' ORDER BY Entity_LegalAddress_Country) AS codes
FROM read_parquet('data/samples/gleif/lei2.parquet');
