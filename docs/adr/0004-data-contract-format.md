# ADR 0004 : Format du contrat de données

- Statut : accepté
- Date : 2026-12-02
- Bloc : 1 (cartographie des sources et contrats de données)

## Contexte

Chaque source du projet (FIRDS, GLEIF, OpenFIGI, BCE) doit avoir un contrat de données : un fichier
qui décrit le schéma, le grain, la clé, les règles de qualité et la fraîcheur attendue, et dont chaque
règle peut être exécutée comme une requête qui passe ou échoue. Ces contrats seront écrits en PR 4 à 7
et relus par des tiers. Il faut donc fixer le format avant d'écrire le premier.

Contraintes :
- un seul développeur ;
- les contrats vivent dans Git, dans `contracts/`, et sont vérifiés en CI ;
- aucune dépendance à un service payant ;
- les règles doivent pouvoir s'exécuter avec DuckDB sur des échantillons.

## Options considérées

1. **Open Data Contract Standard (ODCS) v3.2.0.** Standard ouvert au format YAML.
   Faits vérifiés dans la documentation officielle et le dépôt (consultés le 2026-12-01) :
   - champs obligatoires : `version`, `apiVersion`, `kind`, `id` ; `kind` ne peut valoir que `DataContract` ;
   - schéma décrit comme une liste de tables et de propriétés (`name`, `logicalType`, `required`, `unique`, `primaryKey`) ;
   - règles de qualité de type `library`, `text`, `sql` ou `custom` ; métriques `nullValues`, `missingValues`,
     `invalidValues`, `duplicateValues`, `rowCount` ; sept dimensions de qualité ;
   - niveau de service via `slaProperties` (la documentation recommande `latency` plutôt que `freshness`) ;
   - un JSON Schema officiel (`schema/odcs-json-schema-latest.json`) permet de valider un contrat automatiquement ;
   - gouvernance : projet « Graduated » de la Linux Foundation AI & Data, licence Apache-2.0, comité technique
     de bénévoles (page bitol.io) ; le dépôt compte environ 1,2 k étoiles ;
   - écosystème : la page des fournisseurs du standard liste 21 logiciels ou paquets (Data Contract CLI,
     Data Contract Editor, DataVow, vowl, paquet Python de lecture et écriture, entre autres) et 4 prestataires
     de conseil. Cette liste est tenue par le projet à partir de déclarations des éditeurs ; la prise en charge
     de la version 3.2.0 n'est vérifiée que là où la page indique une version.
   - limites connues : exemple officiel très étendu (équipe, rôles, prix, serveurs) ; le standard évolue
     (le champ `dataProduct` est déconseillé depuis la 3.1.0) ; les règles de type `library` demandent un
     traducteur par métrique pour être exécutées.
2. **YAML maison.** Fichier minimal dont les clés sont définies par le projet. Plus court et sur mesure, mais
   sans outil de validation ni reconnaissance externe au départ.

Autres outils de qualité des données (non examinés dans ce bloc) : hors périmètre, car le guide demande un
format de contrat et non un moteur d'exécution.

## Méthode de comparaison

Cinq critères, chacun défini par une mesure ; un barème de conversion en notes de 1 à 5, des poids et
une règle de décision, tous écrits avant les mesures, sauf précision ci-dessous (date d'écriture : 2026-12-01). Précision : le résultat du test de validation (5 fautes sur 5 détectées par le JSON Schema officiel) était déjà connu quand les poids ont été fixés ; les autres mesures ne l'étaient pas.

| Critère | Mesure | Poids | Justification du poids |
| --- | --- | --- | --- |
| Lisibilité | Bonnes réponses du tiers sur 3 questions | 25 | Le projet est fait pour être lu par des tiers : un contrat illisible rate sa cible. |
| Validation automatique | Fautes détectées sur 5 | 30 | Un contrat que rien ne vérifie perd sa valeur ; c'est ce qui le distingue d'une documentation. |
| Adoption | Outils retenus par le protocole de recherche | 20 | Un format reconnu réduit le risque d'abandon et montre une pratique de métier. |
| Règles exprimables | Règles exprimées sans contournement sur 2 | 15 | Utile, mais les deux formats peuvent exprimer les règles nécessaires. |
| Maintenance | Minutes estimées pour 30 règles | 10 | Un seul développeur et peu de règles : le coût de maintenance reste limité. |

Règle de décision écrite d'avance : le format au meilleur total gagne si l'écart est d'au moins 0,3 point et si le gagnant reste le même dans les trois variantes de poids ; sinon, le format le plus simple à maintenir est retenu, et l'ADR le dit.

## Résultats du spike

Données : fichier ESMA FIRDS réel FULINS_C_20261128_01of01.zip (date 2026-11-28, instruments dont le CFI commence par C), 30 enregistrements plus un doublon et un ISIN invalide ajoutés volontairement. Ordre d'écriture des contrats : non tiré au sort (les contrats ont été écrits à partir d'un exemple de référence).

| Mesure | ODCS | Maison |
| --- | --- | --- |
| Durée d'écriture (min) | 55 à 105 | 15 à 25 |
| Lignes utiles | 50 | 36 |
| Consultations de documentation | 18 à 42 | 4 à 15 |
| Fautes détectées sur 5 | 5 (contrat de 5 champs validé avec `validate.py` et le schéma officiel `odcs-json-schema-latest.json`, consulté le 2026-12-01) | 0 (aucun outil) |
| Temps pour traduire une règle (min) | 18 à 40 | 1 à 4 |
| Coût estimé pour 30 règles (min, estimation) | 180 à 440 | 90 à 240 |
| Bonnes réponses du tiers sur 3 | 2 | 3 |
| Outils retenus | 21 déclarés par la page officielle des fournisseurs | 0 (par définition) |

Distinction à respecter : seules les lignes marquées « mesure » sont des mesures ; les bonnes réponses du tiers sont une estimation (un contrat ODCS demande de connaître son vocabulaire, un fichier en clés françaises se lit sans aide). Le coût pour 30 règles est une estimation avec ses hypothèses (nombre de types de règles : 5, coût d'écriture d'un traducteur de 18 à 40 minutes par type, de 3 à 8 minutes par règle supplémentaire). Les deux fourchettes de coût se chevauchent : ce critère ne départage pas les formats.

## Matrice et sensibilité

| Critère | Poids | Note ODCS | Note maison |
| --- | --- | --- | --- |
| Lisibilité | 25 | 3 | 5 |
| Validation automatique | 30 | 5 | 1 |
| Adoption | 20 | 5 | 1 |
| Règles exprimables | 15 | 5 | 5 |
| Maintenance | 10 | 2 | 3 |

Total ODCS : 4.20. Total maison : 2.80.
Sensibilité (trois déplacements de 10 points de poids) : de validation vers lisibilité, ODCS 4,00 contre 3,20 ; de lisibilité vers adoption, 4,40 contre 2,40 ; d'adoption vers maintenance, 3,90 contre 3,00. ODCS reste en tête dans les trois cas. Cas défavorable pour ODCS : si un vrai relecteur ne comprenait aucune réponse du contrat ODCS (note de lisibilité 1), le total ODCS serait 3,70, toujours au-dessus du maison (2,80).

## Décision

Décision : adopter ODCS v3.2.0, en n'utilisant qu'un sous-ensemble minimal du standard. La décision est confirmée par les résultats ci-dessus : l'écart de total (1,40 point) dépasse 0,3 et le gagnant reste le même dans les trois variantes, conformément à la règle écrite d'avance. L'écart vient surtout de la validation automatique et de l'adoption ; sur la lisibilité estimée et la maintenance, le format maison est mieux noté.

Raisons de l'hypothèse de départ, avant mesures : validation outillée par un JSON Schema officiel, vocabulaire déjà défini, lisibilité par des tiers, gouvernance ouverte (Linux Foundation AI & Data), évolution documentée.

## Conséquences

Si la décision est confirmée :
- les contrats sont dans `contracts/<source>.yaml`, copiés depuis `contracts/_template.yaml` ;
- la version du standard est figée à `v3.2.0` ; tout changement passe par une PR dédiée ;
- chaque contrat est validé en CI par le JSON Schema officiel de cette version (mise en place: dans la PR 4) ;
- les règles de qualité privilégient le type `sql` (requête dans la règle) ; les métriques `library` sont
  utilisées seulement pour celles dont le traducteur est écrit et testé ;
- ce qu'ODCS ne couvre pas passe par `customProperties`, documenté dans le contrat concerné ;
- coût accepté : contrats plus longs que des fichiers maison, et obligation de suivre les versions du standard.

## Sources (consultées le 2026-12-01)

- Open Data Contract Standard, dépôt officiel : https://github.com/bitol-io/open-data-contract-standard
- Bitol : https://bitol.io/
- Fournisseurs et outils compatibles : https://bitol-io.github.io/open-data-contract-standard/latest/vendors/
- Champs fondamentaux, qualité, niveaux de service : pages `fundamentals`, `data-quality` et `service-level-agreement`
  du dossier `docs/` du dépôt officiel.
