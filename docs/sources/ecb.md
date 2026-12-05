# Source BCE : taux de change de référence de l'euro

> Page de catalogue. Mesures sur les fichiers complets téléchargés le 2026-12-04 à 09:30:26 UTC (dernier
> jour publié : 2026-12-03), requêtes dans `sql/profiling/ecb/`.

## Identité
- Nom : euro foreign exchange reference rates (taux de change de référence de l'euro)
- Fournisseur : Banque centrale européenne (BCE)
- Page : https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.en.html
- Rythme : selon la page, les taux sont « usually updated at around 16:00 CET every working day, except
  on TARGET closing days » ; la concertation quotidienne a lieu « normally » vers 14:10 CET.
- Usage : la BCE précise que les taux sont publiés « for information purposes only » et que leur
  utilisation pour des transactions est « strongly discouraged ». Ce projet les utilise pour la
  documentation et l'analyse, jamais pour exécuter une transaction.
- Licence : politique de réutilisation des statistiques du SEBC
  (https://www.ecb.europa.eu/stats/ecb_statistics/governance_and_quality_framework/html/usage_policy.en.html) :
  « All publicly available ESCB statistics may be reused free of charge on the condition that the source
  is quoted (e.g. “Source: ECB statistics.”) and that the statistics (including metadata) are not
  modified. » Les deux autres règles pertinentes (le droit ne couvre pas les données de tiers sans
  autorisation ; aucune continuité garantie, les statistiques peuvent être révisées) ont été lues dans le
  texte de la politique tel que le reproduisent des banques centrales nationales. Avis de droits de la
  BCE : https://www.ecb.europa.eu/services/disclaimer/html/index.en.html. Consultées le 2026-12-04.
- Mention à reprendre partout où ces taux sont montrés : « Source: ECB statistics. »
- Conséquence technique : les taux sont conservés tels qu'écrits (texte) dans la couche brute ; aucune
  valeur n'est arrondie, corrigée ni recalculée.

## Accès
Fichiers publics, sans clé, sous https://www.ecb.europa.eu/stats/eurofxref/ :
- `eurofxref-hist.zip` : CSV de l'historique complet (archive d'un seul fichier, `eurofxref-hist.csv`,
  1 936 459 octets) ;
- `eurofxref-hist.xml` : même historique en XML (7,9 Mo) ;
- `eurofxref-daily.xml` : dernier jour publié (1,6 Ko). La page propose aussi `eurofxref.zip` (CSV du
  dernier jour), `eurofxref-hist-90d.xml` (90 derniers jours) et `eurofxref-sdmx.xml` (SDMX-ML), non
  profilés ici.
- Outil du dépôt : `scripts/ecb_to_parquet.py` extrait le CSV et écrit trois Parquet « longs »
  (`csv_long`, `xml_hist_long`, `xml_daily_long`) dans `data/samples/ecb/` (ignoré par git).

## Population mesurée
Les fichiers complets, sans échantillonnage : 7 150 jours du 1999-01-04 au 2026-12-03, 41 devises. Le
CSV a 293 150 couples (jour, devise) dont 70 752 `N/A` ; l'XML historique a les 222 398 couples avec un
taux ; le fichier du jour a 29 taux.

## Grain et clés
- Une ligne par couple (jour, devise) dans le Parquet long ; le CSV d'origine a une ligne par jour et une
  colonne par devise.
- Clé : (`date`, `currency`), unique (0 doublon sur 293 150 couples).
- Le taux est le nombre d'unités de la devise pour un euro (l'euro est la monnaie de base et n'a pas de
  ligne). Une devise sans taux un jour donné vaut `N/A` dans le CSV et est absente de l'XML.

## Colonnes
Colonnes du Parquet produit par `ecb_to_parquet.py`, une ligne par couple (jour, devise).

| Colonne | Rôle | % vide |
|---|---|---|
| `source` | `csv`, `xml_hist` ou `xml_daily` | sans objet |
| `date` | jour, texte `AAAA-MM-JJ` tel qu'écrit dans la source | 0,00 |
| `currency` | code de devise à trois lettres majuscules | 0,00 |
| `rate_raw` | taux en texte brut ; `N/A` dans le CSV quand il manque | 24,14 (en `N/A`, CSV) |
| `jour_n` | rang du jour dans le fichier (1 = premier rencontré, donc le plus récent) | sans objet |

## Problèmes documentés

Fichiers téléchargés le 2026-12-04 à 09:30:26 UTC : `eurofxref-hist.zip` (CSV), `eurofxref-hist.xml` et
`eurofxref-daily.xml`. Le dernier jour publié est le 2026-12-03. Les trois fichiers ont été convertis par
`scripts/ecb_to_parquet.py` en Parquet « longs » (taux conservé en texte, aucune valeur modifiée).
Requêtes dans `sql/profiling/ecb/`. La mesure porte sur le fichier complet de la source, pas sur un
échantillon : 7 150 jours, du 1999-01-04 au 2026-12-03.

### 1. Le CSV écrit un taux absent avec le texte `N/A`, le XML omet la devise
- **Requêtes** : `01_volumetrie.sql`, `02_forme_csv.sql`
- **Résultat** : le CSV contient 293 150 couples (jour, devise), soit 7 150 jours fois 41 devises. 70 752
  valent le texte `N/A` (24,14 %), 222 398 portent un taux. Aucune valeur n'est un vrai `NULL`
  (`taux_null` = 0). Le XML historique contient exactement 222 398 lignes : les couples sans taux n'y
  figurent pas. Chaque ligne du CSV (7 151 avec l'en-tête) a 43 champs, soit `Date`, 41 devises et une
  colonne finale vide due à une virgule en fin de ligne (7 151 lignes sur 7 151).
- **Interprétation** : un contrôle « valeur non nulle » ou `SUMMARIZE` ne voient aucun taux manquant dans
  le CSV, alors qu'un couple sur quatre n'a pas de taux. Même cas que le texte `NULL` de GLEIF.
- **Action** : à l'entrée dans la couche de travail, convertir `N/A` en vrai `NULL` et supprimer la
  colonne vide finale ; garder le texte brut dans la couche brute.

### 2. Douze devises sur 41 n'ont plus de taux : seules 29 sont actuelles
- **Requêtes** : `04_devises.sql`, `01_volumetrie.sql`
- **Résultat** : le 2026-12-03, 29 devises ont un taux (`xml_daily` : 29 lignes). 12 devises (29,27 %) n'en
  ont plus. Leur dernier taux :

  | Devise | Dernier taux | Jours avec taux |
  |---|---|---|
  | TRL | 2004-12-31 | 1 537 |
  | ROL | 2005-06-30 | 1 664 |
  | SIT | 2006-12-29 | 2 049 |
  | CYP, MTL | 2007-12-31 | 2 304 |
  | SKK | 2008-12-31 | 2 560 |
  | EEK | 2010-12-31 | 3 074 |
  | LVL | 2013-12-31 | 3 842 |
  | LTL | 2014-12-31 | 4 097 |
  | RUB | 2022-03-01 | 4 333 |
  | HRK | 2022-12-30 | 4 548 |
  | BGN | 2025-12-31 | 6 515 |

  Les mêmes 41 devises figurent dans le CSV et dans l'XML historique (0 devise seulement dans l'un des deux).
- **Interprétation** : le fichier garde les devises disparues. La page de la BCE confirme seulement le cas
  du rouble : publication suspendue « until further notice », dernier taux publié le 1er mars 2022. Pour
  les autres, hypothèse non vérifiée : sortie de la liste à l'adoption de l'euro par le pays ou
  remplacement de la monnaie (les derniers taux tombent surtout en fin d'année).
- **Action** : définir une devise « actuelle » comme « taux au dernier jour du fichier » ; ne pas
  supprimer les devises disparues (les données historiques en ont besoin).

### 3. 134 jours ouvrés sans aucun taux, dont 78 aux quatre jours fériés fixes
- **Requêtes** : `03_dates.sql`
- **Résultat** : entre le 1999-01-04 et le 2026-12-03, il y a 7 284 jours ouvrés (lundi à vendredi) ; 7 150
  ont un taux, 134 n'en ont aucun (1,84 %). Aucun taux ne figure un 1er janvier, un 1er mai, un 25
  décembre ou un 26 décembre (0 jour avec taux sur ces dates). Ces quatre dates comptent 20 (1er mai),
  20 (26 décembre), 19 (1er janvier) et 19 (25 décembre) jours ouvrés sans taux, soit 78. Il en reste 56
  que les requêtes n'expliquent pas ; les dates affichées (03-29, 04-01, 04-02, 04-06, 04-09, 04-10,
  04-18, 04-21) sont en mars et avril.
- **Interprétation** : la page de la BCE dit que les taux sont publiés chaque jour ouvré « except on
  TARGET closing days », sans les lister. Hypothèse non vérifiée : les 56 jours restants sont des
  vendredis saints et lundis de Pâques (2 jours par an sur 28 années donnent 56, mais les dates exactes
  n'ont pas été comparées au calendrier de Pâques). Aucun jour de week-end, aucune date en double,
  aucune date illisible.
- **Action** : ne jamais supposer un taux pour chaque jour ouvré ; pour convertir un montant à une date
  sans taux, la règle (dernier taux précédent) est une décision à consigner avant la PR 9.

### 4. L'islandaise ISK a un trou de 2 341 jours au milieu de sa série
- **Requêtes** : `04_devises.sql`, `07_variations.sql`
- **Résultat** : l'ISK est la seule devise avec des `N/A` entre son premier et son dernier taux : 2 341
  jours. La plus grande variation d'une devise active aux dates consécutives disponibles est celle de l'ISK
  entre le 2008-12-09 (290) et le 2018-02-01 (125,01) : -56,89 %, sur plus de neuf ans. En octobre et
  novembre 2008, l'ISK est publiée avec des valeurs sans décimale (par exemple 197, 265, 305, 205, 215, 240).
- **Interprétation** : une variation calculée entre « deux jours consécutifs disponibles » n'est pas une
  variation journalière quand il y a un trou. La cause du trou et des valeurs rondes de 2008 n'est pas
  établie par ces mesures.
- **Action** : calculer les variations journalières seulement entre deux jours ouvrés successifs du
  calendrier, pas entre deux valeurs successives de la série.

### 5. Le même taux est écrit de deux façons selon le fichier
- **Requêtes** : `05_valeurs.sql`, `06_coherence_csv_xml.sql`
- **Résultat** : sur les 222 398 taux, le CSV et l'XML historique ont le même texte pour les 222 398
  couples (0 différence de texte, 0 de valeur, 0 couple d'un seul côté). Le fichier du jour (29 taux)
  est identique en valeur à l'historique pour les 29 taux, mais 5 ont un texte différent : 5 taux du fichier
  du jour se terminent par un zéro après la virgule (par exemple `0.83400`), contre aucun dans le CSV
  ni dans l'XML historique. Nombre de décimales dans le CSV : de 0 (3 950 taux) à 6 (16 taux), 4 pour
  135 644 taux. Aucun taux nul, négatif, illisible ou de forme incorrecte.
- **Interprétation** : l'historique ne garde pas les zéros finaux, le fichier du jour oui. Comparer
  deux fichiers par texte donnerait 5 faux écarts.
- **Action** : comparer les taux comme des nombres ; garder le texte brut dans la couche brute (la
  politique de réutilisation interdit de modifier les statistiques) et typer un taux en
  `DECIMAL` dans la couche de travail (6 décimales au plus sur ces fichiers).

### 6. Deux codes de devise pour une même monnaie : TRL/TRY et ROL/RON
- **Requêtes** : `05_valeurs.sql`
- **Résultat** : minimum 0,3883 et maximum 1 912 400 sur tout le fichier. TRL va du 1999-01-04 au
  2004-12-31 (1 537 taux), TRY du 2005-01-03 au 2026-12-03 (5 613 taux) : 1 537 + 5 613 = 7 150 jours,
  donc exactement un des deux codes par jour. Dernier TRL 1 836 200, premier TRY 1,815 : rapport
  d'environ 1,01 million. ROL va du 1999-01-04 au 2005-06-30 (1 664 taux), RON du 2005-07-01 au
  2026-12-03 (5 486 taux) : 1 664 + 5 486 = 7 150. Dernier ROL 36 030, premier RON 3,603 : rapport de
  10 000. Le TRY a le plus grand rapport maximum sur minimum du fichier (36,3).
- **Interprétation** : hypothèse non vérifiée : TRL/TRY et ROL/RON sont la même monnaie avant et après
  une redénomination. Les séries se suivent sans trou ni chevauchement et l'échelle change d'un facteur
  proche de 10^6 et de 10^4 ; le facteur officiel n'est pas dans les fichiers de la BCE.
- **Action** : ne pas chaîner deux codes de devise en une seule série sans table de correspondance et
  facteur de redénomination documentés.

### 7. Les plus fortes variations sont soit des événements, soit des artefacts
- **Requêtes** : `07_variations.sql`
- **Résultat** : seules deux variations dépassent 50 % en valeur absolue : TRL +68,17 % le 2001-02-22
  (veille 624 367, jour 1 050 000) et ISK -56,89 % (problème 4). Viennent ensuite ISK +34,52 %
  (2008-10-08), ISK -32,79 % (2008-11-06), TRY -26,59 % (2021-12-21), RUB +24,76 % (2022-02-28), RUB
  +22,40 % (2014-12-16) et CHF -14,40 % (2015-01-15). Nombre de variations de plus de 20 % : TRY 1, TRL 1,
  RUB 2, ISK 4.
- **Interprétation** : plusieurs de ces dates correspondent vraisemblablement à des mouvements de marché
  (hypothèse : les requêtes ne le prouvent pas). Une règle de plausibilité « variation de plus de 50 % » ne signale que deux cas
  sur 222 398 taux.
- **Action** : traiter ces écarts en avertissement, jamais en erreur de chargement.

### 8. 140 ISIN de FIRDS ont une devise sans taux utilisable
- **Requêtes** : `08_croisement_firds.sql`
- **Résultat** : somme des ISIN par devise de notionnel FIRDS : 189 856. EUR : 169 636 (89,35 %), monnaie
  de base, aucun taux nécessaire. Devise à taux BCE actuel (27 devises) : 20 080 (10,58 %). Devise dans la
  liste mais arrêtée (BGN 24, RUB 11, SKK 4, HRK 3) : 42 (0,02 %). Devise absente de la liste BCE
  (16 devises) : 98 (0,05 %), dont `XXX` 63, TWD 8, ARS 5, PGK 4, BMD 3, NGN 3, CLP 2, XOF 2, et 1 pour EGP,
  AED, GHS, ZMW, MAD, DEM, PEN, COP. Soit 140 ISIN (0,07 %) sans taux utilisable.
- **Interprétation** : la somme compte un ISIN une fois par devise ; un ISIN à plusieurs devises serait
  compté plusieurs fois (non vérifié). `XXX` est un code ISO spécial (« aucune devise »), pas une monnaie.
  `DEM` (mark allemand) est une monnaie disparue encore présente dans FIRDS.
- **Action** : la jointure FIRDS vers BCE doit prévoir trois états : EUR (sans conversion), taux
  disponible, pas de taux.

### Observations (ni erreur ni anomalie confirmée)
- Les dates sont toutes au format `AAAA-MM-JJ` (0 nulle, 0 illisible), sans doublon, sans week-end.
- Le CSV et l'XML historique sont triés du plus récent au plus ancien (7 149 jours plus anciens que le
  précédent, 0 dans l'autre sens, 0 égal).
- Le CSV n'a ni retour chariot, ni ligne vide ; il a une seule ligne d'en-tête.
- L'euro n'est pas dans la liste (0 ligne `EUR`) : c'est la monnaie de base.
- Aucun code de devise de forme incorrecte (hors trois lettres majuscules).

### Contrôles passés sans anomalie
| Contrôle | Résultat |
|---|---|
| Couples (jour, devise) en double | 0 sur 293 150 (CSV) |
| Dates de forme incorrecte ou illisibles | 0 sur les trois sources |
| Jours de week-end | 0 sur les trois sources |
| Taux nuls, négatifs ou illisibles | 0 sur 222 398 |
| Taux de forme incorrecte (hors `N/A`) | 0 sur 222 398 |
| CSV contre XML historique (couples, texte, valeur) | 0 écart sur 222 398 couples |
| Fichier du jour contre historique (valeur) | 0 écart sur 29 taux |
| Devises présentes dans un seul des deux fichiers | 0 |
| Codes de devise de forme incorrecte | 0 |
| Retours chariot, lignes vides dans le CSV | 0 |
