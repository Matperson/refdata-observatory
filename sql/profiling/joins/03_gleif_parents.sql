-- Question : parmi les émetteurs de FIRDS trouvés dans GLEIF, combien ont un parent déclaré, une exception déclarée, ou ni l'un ni l'autre ?
-- Dimension : complétude des relations
-- Dans rr, le nœud de départ est l'entité fille et le nœud d'arrivée son parent. Dans repex, une exception explique l'absence de parent. On mesure les valeurs présentes avant de les interpréter.

SELECT Relationship_StartNode_NodeIDType AS type_noeud_depart, Relationship_RelationshipType AS type_relation,
       Relationship_RelationshipStatus AS statut_relation, COUNT(*) AS lignes
FROM read_parquet('data/samples/gleif/rr.parquet')
GROUP BY ALL
ORDER BY lignes DESC
LIMIT 20;

SELECT ExceptionCategory AS categorie, ExceptionReason AS raison, COUNT(*) AS lignes, COUNT(DISTINCT LEI) AS lei
FROM read_parquet('data/samples/gleif/repex.parquet')
GROUP BY ALL
ORDER BY lignes DESC
LIMIT 20;

WITH emetteurs AS (
    SELECT DISTINCT Issr AS lei
    FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name = true)
    WHERE Issr IN (SELECT LEI FROM read_parquet('data/samples/gleif/lei2.parquet'))
),
avec_parent AS (
    SELECT DISTINCT Relationship_StartNode_NodeID AS lei
    FROM read_parquet('data/samples/gleif/rr.parquet')
),
avec_exception AS (
    SELECT DISTINCT LEI AS lei FROM read_parquet('data/samples/gleif/repex.parquet')
)
SELECT CASE WHEN p.lei IS NOT NULL AND x.lei IS NOT NULL THEN 'relation et exception'
            WHEN p.lei IS NOT NULL THEN 'relation seulement'
            WHEN x.lei IS NOT NULL THEN 'exception seulement'
            ELSE 'ni relation ni exception' END AS situation_de_l_emetteur,
       COUNT(*) AS emetteurs,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS part_pct
FROM emetteurs e
LEFT JOIN avec_parent p ON p.lei = e.lei
LEFT JOIN avec_exception x ON x.lei = e.lei
GROUP BY 1
ORDER BY emetteurs DESC;
