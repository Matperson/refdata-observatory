-- Nombre de couples présents plusieurs fois
SELECT COUNT(*) AS couples_en_doublon
FROM (
    SELECT FinInstrmGnlAttrbts_Id, TradgVnRltdAttrbts_Id
    FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true)
    GROUP BY 1, 2
    HAVING COUNT(*) > 1
);

-- Les 20 premiers doublons
SELECT FinInstrmGnlAttrbts_Id AS isin, TradgVnRltdAttrbts_Id AS mic, COUNT(*) AS n
FROM read_parquet('data/samples/firds/FULINS_*.parquet', union_by_name=true)
GROUP BY 1, 2
HAVING COUNT(*) > 1
ORDER BY n DESC, isin
LIMIT 20;
