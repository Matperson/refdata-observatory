# Source GLEIF (Global Legal Entity Identifier Foundation)

> Page de catalogue. Mesures sur l'échantillon du 2026-12-03, requêtes dans `sql/profiling/gleif/`.

## Identité
- Nom : GLEIF, fichiers concaténés (« Concatenated Files »)
- Fournisseur : Global Legal Entity Identifier Foundation (Bâle, Suisse)
- Page de téléchargement : https://www.gleif.org/en/lei-data/gleif-concatenated-file/download-the-concatenated-file
- Licence : CC0 (« The data available through the Access Service are provided under the CC0 licence »,
  LEI Data Terms of Use, https://www.gleif.org/en/meta/lei-data-terms-of-use). Consultée le 2026-12-04.
  Les conditions interdisent aussi de laisser croire que GLEIF cautionne ce travail.
- Fréquence de publication : trois publications par jour d'après la page de téléchargement
  (intervalle de 8 h retenu dans `contracts/gleif.yaml`).

## Fichiers
| Fichier | Contenu | Enregistrements (2026-12-03) | Balise XML | Colonnes |
|---|---|---|---|---|
| lei2 | Niveau 1 (LEI-CDF v3.1) : qui est qui | 3 516 006 | `LEIRecord` | 77 |
| rr | Niveau 2 (RR-CDF v2.1) : relations de propriété | 681 387 | `RelationshipRecord` | 22 |
| repex | Niveau 2 : exceptions de déclaration | 6 355 082 | `Exception` | 4 |

- Les trois nombres d'enregistrements sont identiques à ceux de l'en-tête de chaque fichier : la
  conversion en Parquet n'a perdu aucune ligne (requête `01_volumetrie.sql`).
- Format dans le ZIP : un fichier XML par ZIP (pas de CSV). Conversion en Parquet par
  `scripts/zip_xml_to_parquet.py`, qui lit le XML en flux pour limiter la mémoire.
- Aplatissement : le nom d'une colonne est le chemin des balises joint par `_`
  (par exemple `Entity_LegalAddress_Country`). Une balise répétée dans un enregistrement est jointe par `|`
  (les périodes de rr ne sont alors pas alignées entre elles).

## Grain et clés
- lei2 : une ligne par enregistrement de LEI. Clé attendue : `LEI`, **non unique** : 314 LEI sont
  présents plusieurs fois (629 lignes), voir le problème 3.
- rr : une ligne par relation. Le nœud de départ (`Relationship_StartNode_NodeID`) est l'enfant et le
  nœud d'arrivée (`Relationship_EndNode_NodeID`) le parent, d'après le format RR-CDF (RR-CDF 2.1,
  https://www.gleif.org/en/about-lei/common-data-file-format/relationship-record-cdf-format,
  consulté le 2026-12-04). Aucune clé unique n'est établie : 2 994 groupes de relations en doublon,
  aucune copie strictement identique (problème 3).
- repex : une ligne par exception de déclaration pour un LEI (`LEI`, `ExceptionCategory`,
  `ExceptionReason`). Un LEI peut avoir plusieurs raisons (problème 8). Aucune clé unique établie.

## Colonnes utiles
Les pourcentages de vides viennent de `11_nuls.sql` (valeurs NULL SQL uniquement : le texte `NULL`
de `Entity_EntityStatus` n'y est pas compté).

### lei2 (77 colonnes, les principales)
| Colonne | Rôle | % vide |
|---|---|---|
| `LEI` | identifiant de 20 caractères | 0,00 |
| `Entity_LegalName` | dénomination légale | 0,00 |
| `Entity_LegalJurisdiction` | juridiction de constitution | 0,00 |
| `Entity_LegalAddress_Country` | pays de l'adresse légale | 0,00 |
| `Entity_HeadquartersAddress_Country` | pays du siège | 0,00 |
| `Entity_EntityCategory` | catégorie d'entité | 0,00 |
| `Entity_EntityStatus` | ACTIVE, INACTIVE ou le texte `NULL` (inconnu, 9 132 lignes) | 0,00 |
| `Entity_EntityCreationDate` | date de création de l'entité | 17,04 |
| `Registration_InitialRegistrationDate` | première inscription | 0,00 |
| `Registration_LastUpdateDate` | dernière mise à jour | 0,00 |
| `Registration_NextRenewalDate` | prochaine échéance de renouvellement | 0,00 |
| `Registration_RegistrationStatus` | ISSUED, LAPSED, ANNULLED, DUPLICATE, RETIRED… | 0,00 |
| `Registration_ManagingLOU` | organisme gestionnaire | 0,00 |
| `Entity_SuccessorEntity_SuccessorLEI` | LEI du successeur | 98,99 |

Beaucoup de colonnes sont presque toujours vides (adresses secondaires à 98 % à 100 %, numéro de fonds
à 99,59 %, sous-catégorie d'entité à 99,82 %) : elles décrivent des cas rares.

### rr (22 colonnes, les principales)
| Colonne | Rôle | % vide |
|---|---|---|
| `Relationship_StartNode_NodeID` | LEI de l'enfant | 0,00 |
| `Relationship_EndNode_NodeID` | LEI du parent | 0,00 |
| `Relationship_RelationshipType` | type de relation | 0,00 |
| `Relationship_RelationshipStatus` | statut de la relation | 0,00 |
| `Relationship_RelationshipPeriods_RelationshipPeriod_StartDate` | début de la période | 0,05 |
| `Relationship_RelationshipPeriods_RelationshipPeriod_EndDate` | fin de la période | 34,55 |
| `Registration_RegistrationStatus` | statut d'enregistrement de la relation | 0,00 |
| `Registration_NextRenewalDate` | prochaine échéance | 0,86 |

### repex (4 colonnes)
| Colonne | Rôle | % vide |
|---|---|---|
| `LEI` | LEI concerné | 0,00 |
| `ExceptionCategory` | catégorie d'exception | 0,00 |
| `ExceptionReason` | raison de l'exception | 0,00 |
| `ExceptionReference` | référence libre | 99,95 |

## Problèmes documentés

Échantillon : fichiers concaténés GLEIF du 2026-12-03 (lei2 : 3 516 006 lignes ; rr : 681 387 ;
repex : 6 355 082). Les trois nombres sont identiques à ceux de l'en-tête de chaque fichier : la
conversion en Parquet n'a perdu aucun enregistrement (requête 01). Requêtes dans `sql/profiling/gleif/`.
Contrôles complémentaires : `10_controles_complementaires.sql` ; clé de contrôle : `scripts/check_identifiers.py`.

### 1. Un tiers des LEI actifs est en retard de renouvellement
- **Requêtes** : `02_statuts.sql`, `05_renouvellement.sql`
- **Résultat** : 1 228 756 entités ACTIVE ont un enregistrement LAPSED (34,95 % des lignes de lei2) ;
  2 015 255 sont ACTIVE et ISSUED (57,32 %). 99,99 % des LAPSED (1 228 671 sur 1 228 757) ont une
  date de renouvellement dépassée.
- **Interprétation** : un LEI « actif » n'est pas forcément à jour : le statut de l'entité et le
  statut d'enregistrement décrivent deux choses différentes. Se fier au premier seul surestime les
  LEI valides.
- **Action** : pour les jointures, filtrer sur `Registration_RegistrationStatus = 'ISSUED'` quand on
  veut un LEI renouvelé ; documenter le choix.

### 2. Statut d'entité « NULL » (valeur textuelle)
- **Requêtes** : `02_statuts.sql` et un `GROUP BY` sur `Entity_EntityStatus` avec `typeof` et `length`
- **Résultat** : `Entity_EntityStatus` prend trois valeurs : ACTIVE (3 245 279), INACTIVE (261 595) et
  le texte `NULL` (9 132 lignes, 0,26 %). Ce n'est pas une valeur absente : la colonne ne contient
  aucun NULL SQL ni chaîne vide (type VARCHAR, longueur 4). Parmi ces 9 132 lignes : 6 528 DUPLICATE,
  1 807 ANNULLED (tous les ANNULLED), 423 ISSUED et 372 RETIRED.
- **Interprétation** : `NULL` semble être une valeur « statut inconnu » du fichier, à confirmer dans
  le dictionnaire de données GLEIF (non vérifié). Un contrôle de complétude qui teste `IS NULL`
  ne le voit pas, et `SUMMARIZE` non plus (0,00 % de vides sur cette colonne).
- **Action** : traiter le texte `NULL` comme « inconnu » avant toute jointure ou agrégation ;
  règle de contrat de gravité « avertissement » qui compte `= 'NULL'`.

### 3. LEI en doublon dans lei2, et relations en doublon dans rr
- **Requêtes** : `01_volumetrie.sql`, `08_auto_parent.sql`, `10_controles_complementaires.sql` (blocs 1, 5, 9)
- **Résultat** : lei2 a 314 LEI présents plusieurs fois, soit 629 lignes (315 lignes en trop, 0,009 %) ;
  l'un d'eux apparaît 3 fois. Les 10 exemples affichés ont tous le même profil : deux lignes, une
  ISSUED et une PENDING_ARCHIVAL, entité ACTIVE. rr a 2 994 groupes (enfant, parent, type) répétés,
  soit 6 126 lignes (0,90 %), jusqu'à 5 fois : aucun de ces groupes n'est formé de lignes strictement
  identiques (toutes colonnes comparées) et 2 282 ont des statuts différents. repex a 626 lignes en
  trop sur (LEI, catégorie).
- **Interprétation** : pour lei2, il s'agit de deux versions d'un même LEI à des états différents
  (probablement un transfert ou un archivage en cours : non vérifié) ; la clé « un LEI = une ligne »
  n'est donc pas respectée. Ce profil n'est vérifié que sur 10 exemples. Pour rr, les doublons
  sont des variantes (statut, période ou autre colonne) et non des copies : les compter comme des
  relations distinctes serait faux.
- **Action** : règle d'unicité du LEI avec tolérance mesurée (0,009 %) ; pour rr, choisir une règle
  de sélection de la version (par exemple statut actif) avant de compter des relations.

### 4. Relations où l'enfant est son propre parent
- **Requêtes** : `08_auto_parent.sql`, `10_controles_complementaires.sql` (bloc 4)
- **Résultat** : 7 076 relations sur 681 387 (1,04 %). Par type : 5 529 IS_FUND-MANAGED_BY
  (3 168 actives, 1 311 sans statut, 1 050 inactives) ; 1 500 de consolidation, dont seulement 4
  actives ; 30 IS_SUBFUND_OF, 12 IS_INTERNATIONAL_BRANCH_OF, 5 IS_FEEDER_TO.
- **Interprétation** : pour la consolidation, le sous-fonds, la succursale et le feeder, une entité
  qui est son propre parent est illogique ; la quasi-totalité de ces lignes est inactive ou sans
  statut. Pour IS_FUND-MANAGED_BY, une relation d'un fonds avec lui-même peut être légitime
  (fonds autogéré) : je ne l'ai pas vérifié.
- **Action** : règle de contrat « enfant ≠ parent » hors IS_FUND-MANAGED_BY, en avertissement ;
  exclure ces lignes des calculs de hiérarchie.

### 5. Dates de création : valeurs de remplacement massives
- **Requêtes** : `06_dates.sql`, `10_controles_complementaires.sql` (bloc 2)
- **Résultat** : 8 482 créations au 1899-12-31 et 1 167 au 0001-01-02, soit 9 649 lignes (0,27 %) sur
  deux valeurs seulement ; la date minimale est 0001-01-01. D'autres dates anciennes sont répétées
  (1799-12-31 : 75, 1753-01-01 : 43, 1500-01-01 : 26). 47 créations après la date du fichier
  (maximum 2027-04-01) ; 778 créations postérieures à la dernière mise à jour ; 198 renouvellements
  antérieurs à la première inscription. 0 date illisible.
- **Interprétation** : 1899-12-31 et 0001-01-02 sont répétées des milliers de fois : ce sont des
  valeurs de remplacement et non de vraies dates. Les dates se terminant par 12-31 ou 01-01
  suggèrent une année seule stockée comme date complète (non vérifié). Une création future peut
  être une création prévue (non vérifié).
- **Action** : règle de contrat « création entre 1900-01-01 et la date du fichier » avec tolérance
  mesurée, en avertissement.

### 6. Hiérarchie : parent absent et exception absente
- **Requêtes** : `09_sans_parent.sql`, `10_controles_complementaires.sql` (bloc 8)
- **Résultat** (3 516 006 entités) : 177 439 ont un parent direct (5,05 %) ; 3 147 318 n'en ont pas
  mais ont une exception de déclaration (89,51 %) ; 191 249 n'ont ni l'un ni l'autre (5,44 %) ;
  33 532 ont à la fois un parent direct et une exception (0,95 %). En ne gardant que les relations
  actives : 127 127 ont un parent direct actif (3,62 %), 208 039 n'ont ni parent actif ni exception
  (5,92 %), et seulement 10 ont un parent actif et une exception.
- **Interprétation** : l'apparente contradiction (33 532 entités) vient des relations inactives ou
  annulées ; elle tombe à 10 sur les relations actives. En revanche, 208 039 entités n'ont ni parent
  actif ni exception : un manque de déclaration, sans filtre sur le statut de l'entité (une entité
  retirée peut y figurer : non vérifié).
- **Action** : ne jamais lire « pas de parent » comme « entité indépendante » sans consulter repex ;
  filtrer les relations sur `ACTIVE`.

### 7. Intégrité référentielle presque parfaite, avec des LEI de test
- **Requêtes** : `07_relations_orphelines.sql`, `10_controles_complementaires.sql` (blocs 6, 10)
- **Résultat** : 1 enfant de rr sur 382 539 absent de lei2 ; 85 parents sur 102 226 (0,083 %) ;
  1 LEI de repex sur 3 188 705. Tous les nœuds de rr sont de type LEI. Parmi les 10 parents absents
  les plus utilisés figurent `549300TESTLEI0000258` (3 relations, dont le nom contient « TEST ») et
  `00000000000000000000` (1 relation).
- **Interprétation** : les trois fichiers sont cohérents entre eux à moins de 0,1 % près. Un LEI de
  test et un LEI formé de zéros dans des relations publiées sont des valeurs factices. Le LEI de
  zéros échoue bien à la clé de contrôle (voir le point 9).
- **Action** : règle de contrat « enfant et parent présents dans lei2 » avec tolérance 0,1 % ;
  signaler les LEI de test.

### 8. Raisons d'exception multiples ou répétées
- **Requête** : `02_statuts.sql`
- **Résultat** : 94 combinaisons de (catégorie, raison) ; certaines raisons sont répétées dans un
  même enregistrement (par exemple « NO_LEI|NO_LEI » ou trois fois « NON_CONSOLIDATING »).
- **Interprétation** : une exception peut porter plusieurs raisons, parfois répétées. La conversion
  en Parquet joint les valeurs répétées par « | », ce qui rend la colonne composite.
- **Action** : pour une analyse par raison, éclater la colonne (`string_split`) et dédoublonner.

### 9. Clé de contrôle (modulo 97) invalide : uniquement des enregistrements annulés ou en doublon
- **Requêtes** : `scripts/check_identifiers.py` (colonnes `LEI` de lei2 et de repex,
  `Relationship_StartNode_NodeID` et `Relationship_EndNode_NodeID` de rr) ; analyse ponctuelle des LEI
  invalides de lei2 par statut, organisme gestionnaire, préfixe, pays et année.
- **Résultat** : lei2 : 256 LEI invalides sur 3 515 691 distincts (0,0073 %) ; rr enfants : 0 sur
  382 539 ; rr parents : 11 sur 102 226 (0,011 %) ; repex : 47 sur 3 188 705 (0,0015 %).
  Les 256 invalides de lei2 sont 255 ANNULLED (14,11 % des 1 807 enregistrements annulés) et
  1 DUPLICATE ; aucun n'est ISSUED, LAPSED, RETIRED ou en attente. Ils ont tous le statut d'entité
  `NULL` (texte). 249 sur 256 ont été inscrits en 2014 ou 2015. Ils se concentrent sur quelques préfixes :
  3912 (130), 5791 (68, soit 48,92 % du préfixe, tous en Argentine), 5555 (37 sur 37), 5586 (10).
  La clé présente diffère de la clé attendue dans tous les cas, sans écart constant.
- **Interprétation** : une clé de contrôle invalide est associée presque exclusivement à un
  enregistrement annulé ou en doublon : hors de ces deux statuts, 0 LEI invalide. Je n'ai pas établi
  pourquoi ces LEI sont mal formés ni si l'annulation en est la conséquence ; il s'agit d'une
  association, pas d'une cause démontrée. Elle suggère que ces LEI datent des premières années du
  système (2014-2015) et d'un petit nombre d'émetteurs. Mon hypothèse initiale d'un « code généré avec
  des lettres de A à K » portait sur dix exemples seulement : sur les 256 cas, tous les caractères
  alphanumériques apparaissent. Les 11 parents invalides de rr et les 47 LEI de repex n'ont pas
  été analysés par statut.
- **Action** : règle de contrat sur la clé de contrôle limitée aux enregistrements ni ANNULLED ni
  DUPLICATE (seuil 0, mesuré 0) ; ne pas exclure les annulés des jointures sans le dire.

### 10. Date de création absente pour une ligne sur six
- **Requête** : `11_nuls.sql` (et l'analyse ponctuelle de l'étape 9)
- **Résultat** : 598 958 lignes de lei2 (17,04 %) n'ont pas de date de création d'entité.
- **Interprétation** : la date est absente (balise vide ou manquante), non illisible (0 date
  illisible, point 5). Je n'ai pas cherché le lien avec le statut ou l'organisme.
- **Action** : traiter `Entity_EntityCreationDate` comme nullable ; ne pas calculer d'ancienneté
  sans écarter ces lignes.

### Observations (ni erreur ni anomalie confirmée)
- 118 LEI ISSUED ont une date de renouvellement dépassée d'un seul jour (retard minimal, médian et
  maximal = 1) : très probablement un décalage de mise à jour de la veille (non vérifié).
- 86 LEI LAPSED n'ont pas de date de renouvellement dépassée (1 228 757 moins 1 228 671).
- 235 codes pays distincts ; 0 vide, 0 hors forme à 2 lettres ; 4 juridictions vides. Le code XK
  (Kosovo) concerne 47 lignes (0,0013 %) ; il n'est pas dans l'ISO 3166-1 officiel, d'après ce que je
  sais (à confirmer dans la liste officielle).
- Format du LEI : 0 anomalie de longueur ou de motif dans lei2, rr (enfant et parent) et repex.

### Contrôles passés sans anomalie
| Contrôle | Résultat |
|---|---|
| Nombre de lignes = en-tête du fichier | 3 516 006, 681 387, 6 355 082 : identiques |
| LEI de longueur 20 et motif respecté | 0 anomalie sur lei2, rr, repex |
| Pays vide ou hors forme | 0 sur 3 516 006 lignes |
| Dates illisibles | 0 |
| Mise à jour dans le futur | 0 ; inscription après mise à jour : 0 |
| Clé de contrôle des LEI enfants de rr | 0 invalide sur 382 539 |
| Relations en doublon : copies strictement identiques | 0 groupe sur 2 994 |
