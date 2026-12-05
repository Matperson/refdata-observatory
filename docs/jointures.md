# Jointures entre sources : grain, appariement et questions métier

> Mesures du 2026-12-05, requêtes dans `sql/profiling/joins/`. Périmètre : les fichiers FIRDS
> `FULINS_E_*.parquet` (instruments dont le code CFI commence par E, livraison du 2026-11-28), GLEIF
> (`lei2`, `rr`, `repex`), l'échantillon OpenFIGI de 2 000 ISIN interrogés le 2026-12-04 et le fichier
> complet de la BCE (dernier jour 2026-12-03). Les fichiers FIRDS C et le delta ne sont pas inclus.

## Schéma conceptuel

`FIRDS_COTATION` est le grain réel du fichier FIRDS (une ligne = un instrument sur un lieu de négociation).
`FIRDS_INSTRUMENT` est l'entité logique obtenue en regroupant par ISIN.

```mermaid
erDiagram
    FIRDS_INSTRUMENT ||--|{ FIRDS_COTATION : "se negocie sur"
    FIRDS_INSTRUMENT }o--|| GLEIF_ENTITE : "emis par (Issr = LEI)"
    GLEIF_ENTITE ||--o{ GLEIF_RELATION : "est fille de (rr)"
    GLEIF_ENTITE ||--o{ GLEIF_EXCEPTION : "declare une exception (repex)"
    FIRDS_INSTRUMENT ||--o{ OPENFIGI_FIGI : "a pour FIGI (ISIN)"
    FIRDS_INSTRUMENT }o--o| BCE_DEVISE : "libelle en (NtnlCcy)"
    BCE_DEVISE ||--o{ BCE_TAUX : "a pour taux"

    FIRDS_INSTRUMENT {
        string isin PK
        string cfi
        string devise_notionnel
        string lei_emetteur FK
    }
    FIRDS_COTATION {
        string isin FK
        string mic
        date premiere_negociation
    }
    GLEIF_ENTITE {
        string lei PK
        string statut_entite
        string statut_enregistrement
    }
    GLEIF_RELATION {
        string lei_fille FK
        string lei_parent
        string type_relation
        string statut_relation
    }
    GLEIF_EXCEPTION {
        string lei FK
        string categorie
        string raison
    }
    OPENFIGI_FIGI {
        string isin FK
        string figi PK
        string composite_figi
        string share_class_figi
    }
    BCE_DEVISE {
        string code PK
    }
    BCE_TAUX {
        string code FK
        date jour
        string taux
    }
```

## Taux d'appariement mesurés

| Jointure | Clé | Population | Résultat |
|---|---|---|---|
| FIRDS vers GLEIF | `Issr` contre `LEI` | 17 430 émetteurs distincts, 189 856 ISIN | 17 430 émetteurs trouvés (100 %), 189 856 ISIN dont l'émetteur est trouvé (100 %) |
| FIRDS vers OpenFIGI | ISIN | échantillon de 2 000 ISIN | 1 899 trouvés (94,95 %), 101 sans FIGI |
| FIRDS vers BCE | devise de notionnel | 189 856 ISIN | 169 636 en EUR (89,35 %), 20 080 avec taux actuel (10,58 %), 140 sans taux utilisable (0,07 %) |
| GLEIF, parent des émetteurs FIRDS | `rr` (fille) et `repex` | 17 430 émetteurs | 986 relation seulement (5,66 %), 15 677 exception seulement (89,94 %), 549 les deux (3,15 %), 218 ni l'une ni l'autre (1,25 %) |

Un taux d'appariement mesure l'existence de la clé de l'autre côté, pas la cohérence des attributs : aucun
nom, aucun pays ni aucun type n'a été comparé entre sources dans cette étape.

## Problèmes documentés

### 1. FIRDS est au grain « cotation » : la jointure sur l'ISIN multiplie les lignes
- **Requêtes** : `01_grain_firds.sql`, `04_firds_openfigi.sql`
- **Résultat** : 738 071 lignes pour 189 856 ISIN, soit 3,89 lignes par ISIN en moyenne ; le couple (ISIN,
  lieu) est unique (0 ligne en trop). 25 399 ISIN (13,38 %) ont un lieu, 20 034 (10,55 %) deux, 133 438
  (70,28 %) de trois à cinq, 10 985 (5,79 %) six ou plus. Jointure naïve de l'échantillon OpenFIGI (14 272
  lignes) sur l'ISIN de FIRDS : 169 878 lignes, soit un facteur de 11,90.
- **Interprétation** : le facteur combine les deux côtés (plusieurs FIGI par ISIN, plusieurs lieux par ISIN).
  Un total calculé après une telle jointure serait faux. Mesuré : aucun ISIN n'a plusieurs émetteurs, plusieurs
  devises ni plusieurs codes CFI d'un lieu à l'autre (0 sur 189 856), donc ces trois attributs se lisent au
  niveau de l'ISIN sans règle de choix.
- **Action** : ramener FIRDS au grain de l'ISIN (un ISIN, une ligne) avant toute jointure, et comparer les
  comptages avant et après chaque jointure.

### 2. Le nom de l'instrument diffère d'un lieu à l'autre pour trois ISIN sur quatre
- **Requête** : `01_grain_firds.sql`
- **Résultat** : 145 833 ISIN sur 189 856 (76,81 %) ont plusieurs valeurs distinctes de nom complet
  (`FinInstrmGnlAttrbts_FullNm`) selon le lieu.
- **Interprétation** : non examiné. Les écarts n'ont pas été affichés ; on ne sait pas s'il s'agit d'une
  mise en forme (casse, suffixes) ou de noms réellement différents.
- **Action** : ne pas utiliser le nom comme attribut d'un ISIN sans règle de choix documentée ; regarder des
  exemples avant de comparer les noms avec OpenFIGI ou GLEIF.

### 3. Des LEI en double dans `lei2` ajoutent des lignes à la jointure
- **Requête** : `02_firds_gleif.sql`
- **Résultat** : `lei2` a 3 516 006 lignes pour 3 515 691 LEI distincts, soit 315 lignes en trop, et 0 LEI
  vide. Trois émetteurs de FIRDS ont leur LEI sur plusieurs lignes de GLEIF. La jointure FIRDS vers `lei2`
  passe de 738 071 à 738 093 lignes : 22 lignes en trop (0,003 %).
- **Interprétation** : la cause des doublons n'a pas été examinée. Le fan-out est
  minuscule ici, mais une jointure suivie d'une somme ne serait plus exacte.
- **Action** : choisir une règle de dédoublonnage de `lei2` (par exemple la ligne la plus récemment mise à
  jour) avant la jointure, et la documenter dans l'ADR sur l'identité d'un émetteur.

### 4. Tous les émetteurs sont trouvés dans GLEIF, mais un quart a un enregistrement échu
- **Requête** : `02_firds_gleif.sql`
- **Résultat** : sur 17 430 émetteurs : `ISSUED` / `ACTIVE` 12 705 (72,89 %), `LAPSED` / `ACTIVE` 4 615
  (26,48 %), `RETIRED` / `INACTIVE` 102 (0,59 %), `DUPLICATE` 3, `PENDING_TRANSFER` 2, LEI sur plusieurs
  lignes 3 (ensemble 0,05 %). Le statut d'entité des trois `DUPLICATE` s'affiche `NULL` ; la requête
  remplace un vrai `NULL` par « (vide) », donc c'est le texte `NULL` (voir le catalogue GLEIF).
- **Interprétation** : « trouvé dans GLEIF » ne veut pas dire « à jour ». `LAPSED` désigne vraisemblablement
  un enregistrement dont le renouvellement n'a pas été fait : à confirmer dans la documentation GLEIF avant
  de s'en servir dans un indicateur. Le nombre d'ISIN concernés n'a pas été mesuré.
- **Action** : la jointure ne doit pas se contenter de « présent ou absent » ; l'indicateur de cohérence entre
  sources doit distinguer les statuts. Trois émetteurs avec le statut `DUPLICATE` sont à examiner.

### 5. Beaucoup d'émetteurs n'ont qu'une exception déclarée, 218 n'ont ni relation ni exception
- **Requête** : `03_gleif_parents.sql`
- **Résultat** : 15 677 émetteurs (89,94 %) ont une exception dans `repex` sans relation dans `rr`, 986
  (5,66 %) une relation sans exception, 549 (3,15 %) les deux, 218 (1,25 %) ni l'une ni l'autre. Dans `repex`,
  les catégories sont `DIRECT_ACCOUNTING_CONSOLIDATION_PARENT` et `ULTIMATE_ACCOUNTING_CONSOLIDATION_PARENT`
  ; les raisons les plus fréquentes sont `NATURAL_PERSONS`, `NON_CONSOLIDATING`, `NO_KNOWN_PERSON`,
  `NO_LEI` et `NON_PUBLIC`. Plusieurs raisons sont collées dans une même cellule avec le séparateur `|`,
  dans des ordres différents (`NO_KNOWN_PERSON|NATURAL_PERSONS` et `NATURAL_PERSONS|NO_KNOWN_PERSON`
  apparaissent tous les deux).
- **Interprétation** : « relation » veut dire ici « au moins une ligne de `rr` où l'émetteur est l'entité
  fille », quel que soit le type : `IS_DIRECTLY_CONSOLIDATED_BY`, `IS_ULTIMATELY_CONSOLIDATED_BY`,
  `IS_FUND-MANAGED_BY`, `IS_SUBFUND_OF`, etc. Ce n'est pas un parent de consolidation. Le statut de relation
  affiche `NULL` pour 21 614 lignes de `IS_ULTIMATELY_CONSOLIDATED_BY` entre autres : vrai `NULL` ou texte,
  non vérifié. Le sens de l'absence de relation et d'exception pour les 218 émetteurs n'est pas
  établi.
- **Action** : pour un indicateur « émetteur sans parent déclaré », restreindre les relations aux types de
  consolidation et normaliser la colonne des raisons (une raison par ligne) avant tout comptage.

### 6. OpenFIGI : 5 % d'ISIN sans FIGI, presque tous de famille EY
- **Requête** : `04_firds_openfigi.sql`
- **Résultat** : 1 899 ISIN sur 2 000 trouvés (94,95 %). Par famille CFI : `EY` 1 683 trouvés sur 1 781
  (94,50 %), `ES` 182 sur 184 (98,91 %), `ED` 33 sur 34 (97,06 %), `EP` 1 sur 1. Sur les 101 ISIN non trouvés,
  98 sont `EY` (97,03 %). 1 677 ISIN ont un seul FIGI, 26 de 2 à 9, 78 de 10 à 49, 118 de 50 ou plus.
- **Interprétation** : la différence de taux entre familles repose sur un échantillon dont `ED` et `EP`
  n'ont que 34 et 1 ISIN : à ne pas lire comme une différence établie. Le biais « CFI en E » du périmètre FIRDS
  vaut aussi pour ce taux : les ISIN d'autres catégories ne sont pas mesurés.
- **Action** : ne pas étendre le taux de 94,95 % à tout FIRDS ; mesurer sur un échantillon par famille avant
  de le publier comme indicateur.

### 7. BCE : 140 ISIN sans taux utilisable, aucun ISIN à plusieurs devises
- **Requêtes** : `05_firds_bce.sql`, `01_grain_firds.sql`
- **Résultat** : EUR 169 636 ISIN (89,35 %), taux actuel 20 080 (10,58 %), `XXX` 63 (0,03 %), taux arrêté 42
  (0,02 %), devise absente de la liste BCE 35 (0,02 %). Aucun ISIN n'a plusieurs devises (0 sur 189 856) : le
  comptage par devise de la page BCE et le comptage par ISIN coïncident.
- **Interprétation** : `XXX` est un code ISO spécial (« aucune devise »), pas une devise manquante. Les
  140 ISIN sans taux utilisable sont `XXX` (63), taux arrêté (42) et absente de la liste (35).
- **Action** : la jointure FIRDS vers BCE prévoit trois états : EUR (sans conversion), taux disponible,
  pas de taux ; la règle de conversion à une date sans taux reste à décider (ADR sur le grain et la
  conversion).

### Observations (ni erreur ni anomalie confirmée)
- Aucun ISIN de FIRDS sans émetteur renseigné (0 sur 189 856) et aucun ISIN avec un émetteur renseigné
  seulement sur une partie de ses lignes.
- Les 17 430 LEI d'émetteurs sont tous présents dans `lei2` (0 émetteur introuvable).
- Dans `rr`, le type du nœud de départ vaut `LEI` pour toutes les lignes affichées.

## Les 10 questions métier

| N° | Question | Sources | Grain | État après cette étape |
|---|---|---|---|---|
| 1 | Quelle part des instruments FIRDS a un émetteur (LEI) renseigné et valide ? | FIRDS | un instrument (ISIN) | Mesuré : 100 % ont un émetteur, tous présents dans GLEIF |
| 2 | Quelle part de ces LEI existe dans GLEIF, avec quel statut ? | FIRDS, GLEIF | un LEI émetteur | Mesuré : 100 % présents, 72,89 % `ISSUED`, 26,48 % `LAPSED` |
| 3 | Quelle part des ISIN FIRDS est retrouvée dans OpenFIGI, et que partagent ceux qui ne le sont pas ? | FIRDS, OpenFIGI | un ISIN | Mesuré sur 2 000 ISIN : 94,95 %, 97,03 % des absents sont `EY` |
| 4 | Combien de FIGI par ISIN, et quel niveau de jointure choisir ? | OpenFIGI | un ISIN | Nombre mesuré (88,31 % à un seul FIGI) ; niveau à décider |
| 5 | Les devises de FIRDS ont-elles un taux BCE utilisable ? | FIRDS, BCE | une devise | Mesuré : 140 ISIN (0,07 %) sans taux |
| 6 | Où les sources divergent-elles sur un même objet (type, nom de l'émetteur) ? | FIRDS, OpenFIGI, GLEIF | un ISIN | Partiel : le nom FIRDS varie selon le lieu pour 76,81 % des ISIN ; comparaison entre sources à faire |
| 7 | Quels émetteurs FIRDS sont inactifs ou sans parent déclaré dans GLEIF ? | FIRDS, GLEIF | un LEI | Mesuré : 102 `RETIRED` / `INACTIVE` et 3 `DUPLICATE`, 218 sans relation ni exception ; types de relation à restreindre |
| 8 | Quel est le taux de doublons et d'identifiants invalides par source ? | les quatre | une source | Partiel : doublons FIRDS 0, `lei2` 315 lignes en trop, identifiants invalides mesurés en PR 5 à 8 ; à consolider dans le score |
| 9 | Comment évolue le score de qualité d'une source d'une livraison à l'autre ? | toutes | une source et une date | À mesurer après l'ingestion de plusieurs livraisons datées |
| 10 | Quelles ruptures ou valeurs anormales entre deux livraisons (MAD) ? | FIRDS, GLEIF, BCE | un indicateur et une date | À mesurer après l'ingestion de plusieurs livraisons datées |

Les questions 9 et 10 ne peuvent pas être mesurées avec une livraison par source : elles dépendent de la
phase d'ingestion.
