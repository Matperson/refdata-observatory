# Source FIRDS (ESMA)

## Identité
- Nom : FIRDS (Financial Instruments Reference Data System)
- Fournisseur : ESMA
- Page officielle : https://registers.esma.europa.eu/publication/searchRegister?core=esma_registers_firds_files
- Licence / conditions de réutilisation :
  Les données FIRDS sont publiées sur les registres de l'ESMA. Leur mention légale indique :
  « Reproduction of all information on this site (REGISTERS information) is authorised
  except as otherwise stated, provided the source is acknowledged ».
  Conditions :
  1. Citer la source (ESMA, FIRDS).
  2. Si les données sont transformées puis republiées, le préciser explicitement
     (« if the REGISTERS information is transformed by the user … and republished
     this must be stated explicitly »).
  3. Ne pas laisser entendre que l'ESMA cautionne un produit ou une publication.
  Pas de licence open data nommée (type CC-BY) : c'est ce régime de réutilisation.
  Source : https://registers.esma.europa.eu/publication/legalNoticePage (consultée le 2026-12-03)
- Format : fichiers ZIP contenant du XML

## Contenu
- Familles de fichiers : le registre propose trois familles de fichiers ZIP/XML (constaté sur la
  page de téléchargement le 2026-12-03) :
  - `FULINS_*` : fichiers complets (état de l'ensemble des instruments) ;
  - `DLTINS_*` : fichiers delta (changements depuis le fichier précédent) ;
  - `FULCAN_*` : annulations.
  Ce projet utilise `FULINS_*` pour le profilage. `FULCAN_*` sert à retirer les couples
  (ISIN, MIC) annulés.
- Clé fonctionnelle : (ISIN, MIC). Confirmée sur l'échantillon FULINS_E du 2026-11-28 : 738 071
  couples (ISIN, MIC) distincts pour 738 071 lignes, 0 doublon (requêtes 01 et 02, exécutées le
  2026-12-03). L'ISIN seul n'est pas une clé : 189 856 ISIN distincts pour 738 071 lignes
  (environ 3,9 lieux de négociation par instrument).
- Fréquence de publication (source : ESMA, « FIRDS – Instructions for download of full and
  delta reference files », §7, https://www.esma.europa.eu/sites/default/files/library/esma65-8-5014_firds_-_instructions_for_download_of_full_and_delta_reference_files.pdf) :
  - `FULINS_*` (fichier complet) : hebdomadaire, le dimanche matin avant 09:00 CET ;
  - `DLTINS_*` (delta : ajouts, modifications, fins, annulations) : quotidien, chaque matin avant 09:00 CET ;
  - `FULCAN_*` (annulations consolidées) : quotidien, chaque matin avant 09:00 CET.
- Volumétrie de l'échantillon (téléchargé le 2026-12-03) :
  - `FULINS_E_20261128` : 2 parties (8,0 Mo + 3,6 Mo compressés) ; 500 000 + 238 071 = 738 071
    enregistrements comptés dans le XML ; converties en deux Parquet (5,8 Mo + 1,8 Mo),
    738 071 lignes au total, 25 colonnes.
  - `FULINS_C_20261128_01of01` : 3,7 Mo compressé, non converti.
  - `DLTINS_20261130_01of01` : 30 Ko compressé, non converti.

## Colonnes (aplaties par scripts/firds_xml_to_parquet.py ; 27 colonnes sur la partie 01, 25 sur la 02)
| Colonne | Signification | Rôle |
|---|---|---|
| FinInstrmGnlAttrbts_Id | ISIN de l'instrument | clé |
| TradgVnRltdAttrbts_Id | MIC du lieu de négociation | clé |
| FinInstrmGnlAttrbts_FullNm | nom complet de l'instrument | description |
| FinInstrmGnlAttrbts_ShrtNm | nom court | description |
| FinInstrmGnlAttrbts_ClssfctnTp | code CFI (ISO 10962) | classification |
| FinInstrmGnlAttrbts_NtnlCcy | devise de notionnel | validité (ISO 4217) |
| FinInstrmGnlAttrbts_CmmdtyDerivInd | indicateur de dérivé sur matières premières | classification |
| Issr | LEI de l'émetteur | jointure avec GLEIF |
| TradgVnRltdAttrbts_IssrReq | indique si l'admission a été demandée par l'émetteur (à confirmer) | contexte |
| TradgVnRltdAttrbts_ReqForAdmssnDt | date de demande d'admission | fraîcheur |
| TradgVnRltdAttrbts_AdmssnApprvlDtByIssr | date d'approbation de l'admission par l'émetteur | fraîcheur |
| TradgVnRltdAttrbts_FrstTradDt | date de première négociation | fraîcheur |
| TradgVnRltdAttrbts_TermntnDt | date de fin de négociation | cycle de vie |
| TechAttrbts_RlvntCmptntAuthrty | autorité compétente concernée | technique |
| TechAttrbts_RlvntTradgVn | lieu de négociation concerné | technique |
| TechAttrbts_PblctnPrd_FrDt | début de la période de publication | fraîcheur |
| DerivInstrmAttrbts_UndrlygInstrm_Sngl_ISIN | ISIN du sous-jacent (dérivé simple) | lien dérivé |
| DerivInstrmAttrbts_UndrlygInstrm_Bskt_ISIN | ISIN d'un panier sous-jacent | lien dérivé |
| DerivInstrmAttrbts_UndrlygInstrm_Sngl_Indx_ISIN | ISIN de l'indice sous-jacent | lien dérivé |
| DerivInstrmAttrbts_UndrlygInstrm_Sngl_Indx_Nm_RefRate_Nm | nom du taux ou indice de référence | lien dérivé |
| DerivInstrmAttrbts_PricMltplr | multiplicateur de prix | dérivés |
| DerivInstrmAttrbts_AsstClssSpcfcAttrbts_Cmmdty_Pdct_Nrgy_Oil_* (3 colonnes) | produit pétrolier sous-jacent (base / sous-produit / sous-produit additionnel) | dérivés matières premières |
| DerivInstrmAttrbts_AsstClssSpcfcAttrbts_Cmmdty_Pdct_Metl_Prcs_* (3 colonnes) | métal précieux sous-jacent (base / sous-produit / sous-produit additionnel) | dérivés matières premières |

Remarque : les colonnes `DerivInstrmAttrbts_*` sont surtout vides sur un fichier d'actions (`FULINS_E`) : c'est attendu, elles ne concernent que les dérivés.

## Problèmes de qualité connus
Voir la section « Problèmes documentés » ci-dessous (PR 4, étape 4).

## Problèmes documentés

Échantillon : `FULINS_E_20261128` (2 parties), 738 071 lignes, 189 856 ISIN distincts, 17 430 LEI
distincts. Requêtes exécutées le 2026-12-03/04 (`sql/profiling/firds/`).

### 1. Dates de première négociation « bouchon » (9999-12-31 et 1900-01-01)
- **Requêtes** : `08_dates.sql`, `11_fraicheur.sql`, `12_valeurs_suspectes.sql` (bloc 1)
- **Résultat** : 56 lignes à 9999-12-31 et 11 lignes à 1900-01-01, soit 67 lignes (0,009 %) sur
  738 071. Les autres dates avant 1971 (1906, 1920, 1942, 1961...) sont isolées (1 à 2 lignes chacune).
- **Interprétation** : 9999-12-31 et 1900-01-01 reviennent de façon répétée : ce sont des valeurs de
  remplacement, pas de vraies dates. Les dates anciennes isolées sont plausibles (sociétés cotées
  depuis longtemps) et ne sont pas des erreurs. Une ligne de plus est dans le futur sans être
  9999-12-31 (57 dates futures au total en `08`, 56 à 9999-12-31).
- **Effet** : ces deux valeurs faussent le délai de publication (de -2 914 191 à +45 867 jours avec
  elles ; de -52 à +19 726 jours sans elles).
- **Action** : règle de contrat « première négociation différente de 9999-12-31 et de 1900-01-01 »
  avec tolérance 0,02 % (mesuré : 0,009 %) ; ces lignes sont signalées, pas supprimées. Une règle
  « avant 1971 » serait fausse : elle rejetterait de vraies dates.

### 2. Date de fin de négociation : renseignée pour près des trois quarts des lignes
- **Requêtes** : `03_nuls.sql`, `08_dates.sql` (bloc cycle de vie), `12_valeurs_suspectes.sql` (bloc 2)
- **Résultat** : 535 888 lignes ont une date de fin (72,61 %) ; seulement 2 169 sont déjà passées
  (0,29 % des lignes). Les 10 dates les plus fréquentes vont du 2026-12-17 au 2027-12-17 ; la plus
  fréquente (2027-03-19) porte 52 789 lignes.
- **Interprétation** : l'hypothèse d'une date « bouchon » unique est infirmée : aucune date lointaine
  ne ressort en tête. Les dates dominantes tombent surtout un jeudi ou un vendredi de mars, juin,
  septembre et décembre (échéances trimestrielles), ce qui évoque des instruments à échéance ; je
  n'ai pas vérifié lesquels. Qu'autant d'instruments de catégorie E aient une échéance reste à expliquer.
- **Action** : ne pas lire « date de fin renseignée » comme « instrument terminé » ; filtrer sur
  les dates passées. Règle de contrat « fin ≥ première négociation » (0 violation mesurée).

### 3. Devises retirées dans le code ISO 4217
- **Requêtes** : `06_devises.sql`, `12_valeurs_suspectes.sql` (bloc 4)
- **Résultat** : SKK 4 lignes, HRK 3, DEM 1 (8 lignes) ; BGN 45 lignes (24 ISIN) ; plus XXX 63 lignes
  (63 ISIN). Total hors XXX : 53 lignes (0,007 %).
- **Interprétation** : SKK (couronne slovaque), HRK (kuna croate) et DEM (mark allemand) sont des
  devises remplacées par l'euro. BGN (lev bulgare) l'est aussi depuis l'adoption de l'euro par la
  Bulgarie en 2026 (à confirmer dans la liste ISO 4217). BGN n'apparaît pas dans `06_devises.sql`
  parce que ma liste de travail le contenait encore. XXX est le code spécial « aucune devise »,
  valide mais inutilisable comme devise réelle.
- **Action** : règle de contrat « devise dans la liste ISO 4217 en vigueur » avec exception
  documentée pour XXX ; retirer BGN de la liste de travail après confirmation.

### 4. Qualité des noms d'instruments
- **Requêtes** : `09_noms.sql`, `12_valeurs_suspectes.sql` (bloc 5)
- **Résultat** : 2 536 noms avec doubles espaces (0,34 %) ; 131 878 tout en majuscules (17,87 %) ;
  37 004 avec caractères hors ASCII (5,01 %) ; 0 vide, 0 espace en début ou fin. 145 833 ISIN sur
  189 856 (76,81 %) ont un nom complet différent d'un lieu de négociation à l'autre.
- **Interprétation** : le nom est un attribut du couple (ISIN, MIC), pas de l'instrument : il est
  saisi par chaque lieu. Les caractères hors ASCII sont légitimes (ü, é, ö) mais risquent de poser
  un problème d'encodage en aval. Certains noms ont des mots collés (« AGNamens-Akt. », exemple de la
  requête 09), probablement hérités de la source. Le dénominateur de 76,81 % inclut des ISIN cotés sur un seul lieu,
  qui ne peuvent pas différer ; la part parmi les ISIN multi-lieux est plus élevée (non mesurée).
- **Action** : ne jamais joindre ou dédoublonner sur le nom ; lire en UTF-8 ; pour un nom d'instrument
  unique, définir une règle de choix en aval.

### 5. Émetteurs très concentrés
- **Requête** : `10_instruments_par_emetteur.sql`
- **Résultat** : 17 430 émetteurs ; médiane 1 instrument, 99e centile 4, maximum 28 611 ;
  les 5 premiers émetteurs portent entre 14 101 et 28 611 ISIN chacun.
- **Interprétation** : distribution très asymétrique. Je n'identifie pas ces émetteurs : à rapprocher
  de GLEIF (PR 5) pour savoir qui ils sont, sans conclure avant.
- **Action** : ne pas supposer « un émetteur = quelques instruments » ; surveiller les LEI extrêmes.

### 6. Publication avant la première négociation
- **Requêtes** : `08_dates.sql`, `11_fraicheur.sql`, `12_valeurs_suspectes.sql` (bloc 3)
- **Résultat** : 18 472 lignes (2,50 %) avec une première négociation postérieure au début de la
  période de publication ; hors les 57 dates futures du point 1, il en reste 18 415 (2,50 %), avec
  un écart maximal de 52 jours. 175 lignes ont une première négociation antérieure à la demande
  d'admission (environ 1,4 % des 12 252 lignes qui ont une demande d'admission). 0 fin de négociation
  avant la demande ou la première négociation.
- **Interprétation** : un écart borné à 52 jours est cohérent avec la publication d'instruments
  avant leur première négociation ; ce n'est pas démontré comme normal, mais rien n'indique une erreur.
  Le délai médian est de 3 jours et le 95e centile de 2 585 jours : beaucoup d'instruments sont
  publiés longtemps après leur première négociation (publication début 2017-11-22 au plus tôt).
- **Action** : pas de règle bloquante sur ce point. Garder « fin ≥ début » (0 violation).

### 7. Colonnes vides ou presque
- **Requête** : `03_nuls.sql`
- **Résultat** : 9 colonnes vides à 100 % (produits pétroliers, métaux, multiplicateur de prix,
  durée de l'indice) ; demande d'admission vide à 98,34 % ; ISIN de panier sous-jacent vide à 99,96 %.
- **Interprétation** : normal pour un fichier d'actions : ces champs ne concernent que les dérivés.
- **Action** : ne pas les inclure dans le contrat pour les actions.

### Contrôles passés sans anomalie
| Contrôle | Résultat |
|---|---|
| Unicité de (ISIN, MIC) | 738 071 couples distincts, 0 doublon (`02_grain.sql`) |
| Format ISIN | 0 anomalie de longueur, de caractères ou de motif (`04`) |
| Clé de contrôle ISIN | 0 invalide sur 117 597 + 72 259 = 189 856 ISIN (`check_identifiers.py`) |
| LEI émetteur | 0 vide, 0 longueur ≠ 20, 0 motif invalide (`07`) ; 0 clé invalide (17 410 + 66 valeurs) |
| CFI | 0 longueur ≠ 6 ; catégorie E à 100 % (échantillon d'actions) (`05`) |
| Nom complet | 0 vide, 0 espace en début ou fin (`09`) |
| Dates | 0 illisible, 0 vide, 0 publication future (`08`) |

Note : les deux parties n'ont aucun ISIN en commun (117 597 + 72 259 = 189 856, égal au total distinct).
