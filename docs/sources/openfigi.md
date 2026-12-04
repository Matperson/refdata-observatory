# Source OpenFIGI (Financial Instrument Global Identifier)

> Page de catalogue. Mesures sur un échantillon de 2 000 ISIN de FIRDS interrogés le 2026-12-04,
> requêtes dans `sql/profiling/openfigi/`.

## Identité
- Nom : OpenFIGI, API de correspondance (mapping) vers les FIGI
- Fournisseur : Bloomberg L.P., autorité d'enregistrement du FIGI, norme de l'Object Management Group (OMG)
- Site : https://www.openfigi.com — documentation de l'API : https://www.openfigi.com/api/documentation
- Licence : les données FIGI sont fournies « under the MIT Open Source license at no cost and as a
  public good » (page d'accueil d'OpenFIGI). La FAQ ajoute que le FIGI « incorporates the MIT open
  source license within the standard itself ». Conditions d'utilisation : https://openfigi.com/docs/terms-of-service
  (dernière mise à jour affichée : 2018-11-27), qui contiennent une dédicace au domaine public et
  autorisent un usage loyal des marques « FIGI » et « OPENFIGI » pour désigner ces identifiants.
  Consultées le 2026-12-04.
- Réserve : Bloomberg invite les utilisateurs à vérifier si une licence auprès d'un fournisseur tiers
  est nécessaire pour faire correspondre ou utiliser leurs identifiants (communiqué de lancement de 2016).
  Ici, les ISIN envoyés viennent de FIRDS (ESMA), dont la licence demande de citer la source.

## Accès
- Pas de fichier complet : « Bulk flat files are not available on the site » (FAQ). L'export de la page
  de recherche est limité à 5 000 résultats. Les données s'obtiennent par l'API.
- API : POST https://api.openfigi.com/v3/mapping, corps = tableau de « jobs »
  (`idType`, `idValue`, filtres facultatifs). Le résultat numéro i correspond au job numéro i.
- Clé d'API facultative, envoyée dans l'en-tête `X-OPENFIGI-APIKEY`. Limites publiées (« des
  approximations, sujettes à changement ») : sans clé 25 requêtes par minute et 10 jobs par requête ;
  avec clé 250 requêtes par minute et 100 jobs par requête.
- Réponses par job : `data` (liste d'instruments), `warning` (aucun FIGI trouvé) ou `error`.
- Outil du dépôt : `scripts/openfigi_map.py` (échantillon d'ISIN de FIRDS, limites de débit
  respectées, reprise après arrêt, écriture en Parquet). La clé est lue dans la variable
  d'environnement `OPENFIGI_API_KEY` ou le fichier `.env` (ignoré par git), jamais écrite en sortie.

## Population mesurée
2 000 ISIN distincts tirés de façon déterministe (graine 42) parmi ceux de FIRDS, interrogés le
2026-12-04 entre 08:48:07 et 08:48:26 UTC. 1 899 ont au moins un FIGI (94,95 %), 101 n'en ont aucun
(5,05 %). 14 272 lignes au total, dont 14 171 avec un FIGI. Cette population ressemble à FIRDS par
pays d'ISIN (87,2 % de DE contre 87,06 %), mais elle n'a pas été comparée sur d'autres dimensions.
Elle ne représente pas OpenFIGI dans son ensemble.

## Grain et clés
- Une ligne par couple (ISIN, FIGI), ou une ligne sans FIGI pour un ISIN que l'API ne reconnaît pas.
- Clé : (`isin`, `figi`) est unique dans l'échantillon (0 doublon). Chaque FIGI correspond à un seul
  ISIN de l'échantillon. Un ISIN peut avoir de nombreux FIGI (maximum 222, voir le problème 3).
- Le FIGI désigne une ligne de cotation. `compositeFIGI` regroupe les lignes d'un même titre dans un
  pays, `shareClassFIGI` les titres d'une même classe d'actions (définitions d'OpenFIGI).

## Colonnes
Colonnes du Parquet produit par `openfigi_map.py`. Les pourcentages de vides portent sur les
14 171 lignes avec un FIGI (`07_nuls.sql`).

| Colonne | Rôle | % vide |
|---|---|---|
| `isin` | ISIN interrogé (venu de FIRDS) | sans objet |
| `kind` | genre de réponse : `data` ou `warning` (aucun `error` observé) | sans objet |
| `message` | texte renvoyé pour `warning` (`No identifier found.`) | sans objet |
| `requested_at` | horodatage UTC de la requête | sans objet |
| `figi` | FIGI de la ligne de cotation, 12 caractères | 0,00 |
| `compositeFIGI` | FIGI composite | 11,81 |
| `shareClassFIGI` | FIGI de classe d'actions | 11,96 |
| `marketSector` | `Equity`, `Corp` ou `Pfd` dans l'échantillon | 0,00 |
| `securityType` | type de titre détaillé (par exemple `Common Stock`, `ADR`, `EURO-ZONE`) | 0,00 |
| `securityType2` | type de titre regroupé (`Common Stock`, `Corp`, `Depositary Receipt`, ...) | 0,00 |
| `exchCode` | code de bourse propre à OpenFIGI (pas un MIC) | 0,00 |
| `ticker` | symbole | 0,00 |
| `name` | nom de l'instrument | 0,00 |
| `securityDescription` | description | 0,16 |
| `metadata` | jamais renseigné dans l'échantillon | 100,00 |

## Problèmes documentés

Échantillon : 2 000 ISIN tirés au hasard (graine 42) parmi les ISIN distincts de FIRDS (fichiers
FULINS), interrogés le 2026-12-04 entre 08:48:07 et 08:48:26 UTC avec une clé d'API (POST
/v3/mapping, `ID_ISIN`). Résultat : 14 272 lignes, dont 14 171 avec un FIGI. Requêtes dans
`sql/profiling/openfigi/`. Clé de contrôle : `scripts/check_identifiers.py --figi-col`.

La population mesurée est « des ISIN de FIRDS interrogés ce jour-là », pas « tout OpenFIGI ». Elle
ressemble à FIRDS par pays d'ISIN (DE : 87,2 % de l'échantillon, 87,06 % de tous les ISIN de FIRDS),
mais cela n'a été vérifié que sur cette dimension.

### 1. Les « actions » de FIRDS sont surtout des certificats, classés Corp par OpenFIGI
- **Requêtes** : `06_valeurs.sql`, `10_controles_complementaires.sql`
- **Résultat** : sur les 1 899 ISIN trouvés, 1 672 (88,05 %) ont `marketSector = Corp`, soit 83,60 %
  des 2 000 ISIN tirés. Pour ces 1 672 ISIN, le code CFI de FIRDS commence par `EY` dans tous les cas
  (1 672 sur 1 672). Chacun a exactement un FIGI. Seuls 226 ISIN (11,90 % des ISIN trouvés) sont
  `Equity` et 1 est `Pfd`. Les 226 `Equity` portent 12 498 des 14 171 lignes. Les noms d'exemple des
  `Corp` sont des noms d'émetteurs (par exemple `BNP EMISSION-U. HANDELSG`).
- **Interprétation** : la catégorie CFI `E` de FIRDS regroupe de vraies actions et, en grande majorité
  dans cet échantillon, des instruments structurés (certificats, notes). `EY` désigne
  vraisemblablement les instruments structurés de participation (à confirmer dans la norme
  ISO 10962, non vérifié ici). L'échantillon est un tirage uniforme d'ISIN, donc ce ratio estime la
  composition de FIRDS pour ces fichiers, avec l'incertitude d'un échantillon de 2 000.
- **Action** : ne jamais lire « CFI commençant par E » comme « action ». Filtrer sur le groupe CFI
  (deuxième lettre) quand on veut des actions.

### 2. Un ISIN sur vingt n'a aucun FIGI, presque toujours sur un seul lieu de négociation
- **Requêtes** : `01_volumetrie.sql`, `02_correspondance.sql`, `09_croisement_firds.sql`,
  `10_controles_complementaires.sql`
- **Résultat** : 101 ISIN sur 2 000 (5,05 %) reçoivent un `warning` dont le message est toujours
  `No identifier found.` Aucun `error`. 100 de ces 101 ISIN n'ont qu'un lieu de négociation dans
  FIRDS ; parmi les ISIN à un lieu (276), 100 ne sont pas trouvés (36,2 %), contre 1 sur 213 à deux
  lieux (0,47 %) et 0 sur 1 511 à trois lieux ou plus. Le lieu `STUB` concerne 92 des 101 ISIN
  (91,09 %). Les 12 exemples affichés (sur 101) sont tous de CFI `EY` et se présentent comme des
  certificats ou des notes. Leur première négociation date de 2015 à 2026, et 97 des 101 ont une date
  de fin dans FIRDS.
- **Interprétation** : association observée, cause non établie. Une hypothèse, non vérifiée :
  OpenFIGI ne couvrirait pas certains produits structurés cotés sur un seul lieu. Le type précis (CFI)
  des 89 autres ISIN sans FIGI n'a pas été regardé.
- **Action** : traiter « aucun FIGI » comme un état attendu, pas comme une erreur de la jointure ;
  règle de contrat de gravité « avertissement ».

### 3. Un ISIN d'action correspond à de nombreux FIGI
- **Requêtes** : `03_cardinalite.sql`, `04_unicite.sql`
- **Résultat** : sur les 1 899 ISIN trouvés, 1 677 (88,31 %) ont un seul FIGI et 222 (11,69 %) en ont
  plusieurs. 118 ISIN (6,21 %) en ont 50 ou plus, avec un maximum de 222. Médiane 1, p99 environ 103.
  208 ISIN ont plusieurs FIGI composites, aucun n'a plusieurs FIGI de classe d'actions. Un fonds
  (`CH1199067674`, `Mutual Fund`) a 212 lignes, 50 codes de bourse et 82 FIGI composites. Les 222 ISIN
  à plusieurs FIGI produisent 12 494 des 14 171 lignes (88,2 %).
- **Interprétation** : un FIGI identifie une ligne de cotation. Le rapport ISIN vers FIGI n'est donc
  pas de 1 pour 1. Les distributions comptées par ligne (valeurs, vides) reflètent surtout les
  actions très cotées, pas la moyenne des ISIN.
- **Action** : choisir explicitement le niveau de jointure (FIGI de cotation, composite ou classe
  d'actions) ; décision à consigner dans un ADR avant la jointure FIRDS-OpenFIGI.

### 4. `exchCode` mélange des codes courts et des noms, et contient le texte `NA`
- **Requêtes** : `06_valeurs.sql`, `07_nuls.sql`, `10_controles_complementaires.sql`
- **Résultat** : les 25 valeurs les plus fréquentes mélangent des codes à deux caractères (`ER`, `EU`,
  `XX`…) et des libellés (`MUNICH`, `STUTTGART`, `FF ZERTIFIKATE`, `EUWAX STUTTGART`). 5 lignes
  valent le texte `NA`, pour 5 ISIN différents, tous de type `Mutual Fund` (produits cotés de
  21Shares et de Leverage Shares).
- **Interprétation** : `exchCode` est une liste propre à OpenFIGI, pas un MIC. La signification de
  `NA` n'est pas établie (code de bourse réel ou valeur manquante). La liste officielle des valeurs
  est exposée par la documentation (GET /v3/mapping/values/:key) mais n'a pas été interrogée.
- **Action** : ne pas joindre `exchCode` à un MIC sans table de correspondance ; vérifier `NA`
  contre la liste officielle avant d'en faire une règle.

### 5. Champs presque ou toujours vides
- **Requête** : `07_nuls.sql` (lignes avec FIGI, soit 14 171)
- **Résultat** : `metadata` est vide dans 100 % des lignes. `shareClassFIGI` est vide à 11,96 %
  (1 695 lignes), `compositeFIGI` à 11,81 % (1 673 lignes), `securityDescription` à 0,16 %. Aucune
  chaîne vide, aucun espace en bordure, et un seul texte sentinelle (problème 4).
- **Interprétation** : `compositeFIGI` est vide dans 1 673 lignes, soit exactement les 1 672 lignes
  `Corp` plus la ligne `Pfd`. Le lien n'a pas été vérifié par une requête.
- **Action** : ne pas exiger `compositeFIGI` ni `shareClassFIGI` ; ne pas utiliser `metadata`.

### 6. Plusieurs noms pour un même ISIN
- **Requête** : `08_coherence.sql`
- **Résultat** : 16 ISIN sur 1 899 (0,84 %) ont plusieurs noms parmi leurs FIGI. Aucun ISIN n'a
  plusieurs secteurs de marché ni plusieurs types de titre.
- **Interprétation** : non examiné. Les 16 cas n'ont pas été affichés.
- **Action** : ne pas supposer un nom unique par ISIN ; regarder ces 16 cas avant d'utiliser `name`.

### Observations (ni erreur ni anomalie confirmée)
- 14 171 FIGI distincts pour 14 171 lignes : aucun couple (ISIN, FIGI) en double, aucune copie, et
  chaque FIGI correspond à un seul ISIN de l'échantillon. Cela ne dit rien des ISIN de FIRDS non tirés.
- Tous les FIGI sont de préfixe `BB` (aucun `KK`).
- La première lettre du CFI vaut `E` pour les 2 000 ISIN tirés.
- Contrôle d'alignement sur 10 ISIN tirés au hasard : pour 9, le nom de FIRDS et le nom d'OpenFIGI désignent le même
  émetteur ou le même titre. Pour `DE000JE22TE4`, FIRDS indique « Commerzbank AG Reverse Capped Bonus Zertifikat »,
  alors que le LEI d'émetteur de FIRDS correspond dans GLEIF à un nom commençant par « J.P. Morgan Structu… » et
  qu'OpenFIGI répond « JP MORGAN SP » (ticker `JPM 0 06/25/27 0053`). OpenFIGI et GLEIF concordent, seul le nom de
  FIRDS diffère ; la raison n'est pas établie.
- Pour les certificats (`Corp`), le champ `name` d'OpenFIGI est le nom de l'émetteur, pas celui de l'instrument :
  `BNP EMISSION-U. HANDELSG` apparaît pour plusieurs instruments différents. Le nom de FIRDS décrit l'instrument
  (échéance, sous-jacent). Les deux noms ne se comparent donc pas directement.

### Contrôles passés sans anomalie
| Contrôle | Résultat |
|---|---|
| Longueur des FIGI, composites et classes d'actions (12) | 0 anomalie |
| Caractères alphanumériques majuscules | 0 anomalie |
| Troisième caractère `G` | 0 anomalie |
| Voyelle en positions 4 à 11 | 0 anomalie |
| 12e caractère numérique | 0 anomalie |
| Clé de contrôle (FIGI) | 0 invalide sur 14 171 valeurs distinctes |
| Clé de contrôle (compositeFIGI) | 0 invalide sur 3 559 valeurs distinctes |
| Clé de contrôle (shareClassFIGI) | 0 invalide sur 226 valeurs distinctes |
| Couples (ISIN, FIGI) en double | 0 |
| Copies strictement identiques | 0 |
| ISIN à plusieurs secteurs de marché ou types de titre | 0 |
| Réponses `error` | 0 |
| Chaînes vides et espaces en bordure | 0 |
