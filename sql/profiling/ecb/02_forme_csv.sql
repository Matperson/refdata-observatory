-- Question : toutes les lignes du CSV ont-elles le même nombre de champs, et que contient la fin de ligne ?
-- Dimension : forme du fichier
-- On lit le CSV brut, ligne par ligne, sans interpréter les colonnes. Le nombre de champs est le nombre de virgules plus un.

SELECT length(l) - length(replace(l, ',', '')) + 1 AS champs, COUNT(*) AS lignes
FROM read_csv('data/samples/ecb/eurofxref-hist.csv', header = false, columns = {'l': 'VARCHAR'},
              delim = '\t', quote = '', escape = '')
GROUP BY 1
ORDER BY 1;

SELECT COUNT(*) AS lignes,
       COUNT(*) FILTER (WHERE l LIKE '%,') AS finissant_par_virgule,
       COUNT(*) FILTER (WHERE contains(l, chr(13))) AS avec_retour_chariot,
       COUNT(*) FILTER (WHERE trim(l) = '') AS lignes_vides,
       COUNT(*) FILTER (WHERE l LIKE 'Date,%') AS lignes_d_en_tete
FROM read_csv('data/samples/ecb/eurofxref-hist.csv', header = false, columns = {'l': 'VARCHAR'},
              delim = '\t', quote = '', escape = '');
