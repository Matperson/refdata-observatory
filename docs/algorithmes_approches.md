# Algorithmes approchés et détection robuste d'anomalies

Cette page compare des calculs exacts et approchés sur les échantillons du dépôt, puis
présente la détection d'anomalies par MAD (écart absolu médian). Elle répond à deux
questions : quand une réponse approchée suffit-elle, et comment détecter une rupture sans
que les valeurs extrêmes faussent la détection elle-même ?

Tout ce qui est chiffré ci-dessous a été mesuré avec les scripts du dépôt. Ce qui est
une explication non vérifiée est signalé « hypothèse ».

## 1. Méthode

- **Nombre de valeurs distinctes** : `COUNT(DISTINCT x)` (exact) contre
  `approx_count_distinct(x)` (HyperLogLog, un compteur à mémoire bornée).
- **Quantiles** : `quantile_cont(x, q)` (exact) contre `approx_quantile(x, q)` (t-digest,
  un résumé compact de la distribution).
- **Mesure** : `scripts/approx_vs_exact.py`. Chaque requête tourne dans un processus
  séparé, 3 fois. Le temps est la médiane du temps d'exécution de la requête seule. La
  mémoire est le pic du processus moins celui d'un processus qui n'exécute que `SELECT 1`
  (70 Mo, coût de Python et de DuckDB eux-mêmes).
- **Environnement** : poste de développement personnel sous Fedora, échantillons du dépôt
  (`data/samples`), version de DuckDB verrouillée dans `uv.lock`.
- **Répétabilité** : le script a été lancé 3 fois de suite sur les mêmes données.

## 2. Résultats : exact contre approché

Dernière exécution :

| Mesure | Exact | Approché | Erreur relative | Temps exact (s) | Temps approché (s) | Mémoire exact (Mo) | Mémoire approché (Mo) |
|---|---|---|---|---|---|---|---|
| ISIN distincts (FIRDS) | 189856 | 185233 | 2.435 % | 0.012 | 0.009 | 32 | 16 |
| LEI distincts (lei2) | 3515691 | 3633111 | 3.340 % | 0.085 | 0.036 | 375 | 158 |
| LEI distincts (repex) | 3188705 | 3311891 | 3.863 % | 0.099 | 0.047 | 430 | 223 |
| ISIN par émetteur, quantile 0.5 | 1 | 1 | 0.000 % | 0.018 | 0.019 | 52 | 52 |
| ISIN par émetteur, quantile 0.9 | 2 | 2 | 0.000 % | 0.018 | 0.018 | 52 | 52 |
| ISIN par émetteur, quantile 0.99 | 4 | 4 | 0.000 % | 0.018 | 0.017 | 51 | 51 |
| Âge de l'enregistrement lei2 (jours), quantile 0.5 | 241 | 243 | 0.830 % | 0.095 | 0.081 | 120 | 65 |
| Âge de l'enregistrement lei2 (jours), quantile 0.99 | 2825 | 2818 | 0.248 % | 0.095 | 0.083 | 119 | 65 |

Variations observées entre les 3 exécutions :

| Mesure | Résultat approché | Erreur relative |
|---|---|---|
| Distincts (ISIN, lei2, repex) | identique aux 3 exécutions | 2,435 %, 3,340 %, 3,863 % |
| Âge lei2, quantile 0,5 | 242 ou 243 jours | de 0,415 % à 0,830 % |
| Âge lei2, quantile 0,99 | de 2 818 à 2 825 jours | de 0 % à 0,248 % |

### Conclusions

- **Distincts : l'erreur est de 2,4 % à 3,9 %, la mémoire est divisée par 1,9 à 2,4.**
  Sur lei2 et repex, le temps est aussi divisé par 2 environ (0,085 à 0,036 s ; 0,099 à
  0,047 s). Sur les ISIN, l'écart de temps (0,012 contre 0,009 s) est du même ordre que le
  bruit de mesure : aucune conclusion.
- **L'erreur des distincts est stable** d'une exécution à l'autre sur ces données, donc
  elle peut être estimée une fois et documentée.
- **Quantiles du nombre d'ISIN par émetteur : erreur nulle**, mais ces valeurs sont de
  petits entiers (1, 2, 4). Ce résultat ne se généralise pas à des quantiles sur des
  valeurs continues. Le temps et la mémoire sont identiques entre exact et approché,
  parce que le coût est dominé par le regroupement par émetteur.
- **Quantiles de l'âge des enregistrements : erreur de 0 % à 0,83 %**, mémoire divisée par 2
  environ (120 Mo contre 65 Mo), temps proche (0,095 contre 0,081 s).
- **Le résultat de `approx_quantile` varie d'une exécution à l'autre** sur les mêmes
  données (médiane de 242 ou 243 jours, quantile 0,99 de 2 818 à 2 825 jours). La cause
  n'est pas vérifiée. Hypothèse : l'ordre de fusion des morceaux lors du calcul parallèle.
  Conséquence : un contrôle qualité qui compare deux exécutions de `approx_quantile` peut
  signaler une différence qui ne vient pas des données.
- **L'erreur relative d'un âge en jours est grossière** : 1 jour d'écart sur 241 donne
  déjà 0,415 %.

## 3. Règle retenue pour l'observatoire

| Usage | Choix | Raison |
|---|---|---|
| Règles d'unicité et de comptage exact dans les contrats (`mustBe: 0`) | **Exact** | Une erreur de 2,4 % à 3,9 % masquerait un doublon isolé. |
| Indicateurs de volumétrie affichés (nombre d'émetteurs, d'instruments) | **Approché acceptable** si l'erreur est affichée | Erreur mesurée de 2,4 % à 3,9 %, mémoire divisée par 2 environ. |
| Quantiles de distribution (âge, concentration) | **Exact** à cette taille de données | Les temps sont proches et le résultat approché n'est pas reproductible d'une exécution à l'autre. |
| Quantiles sur un jeu complet nettement plus volumineux | À remesurer | Non mesuré ici : les échantillons restent petits. |

À cette taille de données, les gains de temps sont de l'ordre du dixième de seconde. Le
bénéfice de l'approché serait réel surtout pour la mémoire et sur des volumes bien plus
grands (hypothèse non testée).

## 4. Détection de ruptures : z-score classique contre MAD

- **z-score classique** : `(x - moyenne) / écart-type`, seuil `|z| > 3`. La moyenne et
  l'écart-type sont eux-mêmes tirés par les valeurs extrêmes.
- **z-score modifié** : `0,6745 × (x - médiane) / MAD`, seuil `|z| > 3,5`
  (Iglewicz et Hoaglin, 1993). La médiane et la MAD résistent aux valeurs extrêmes.
  Les seuils 3 et 3,5 sont des conventions de la littérature, pas des résultats mesurés ici.
- **Implémentation** : `src/refdata/robust_stats.py`, testée dans
  `tests/unit/test_robust_stats.py`.
- **Application** : `scripts/mad_ecb.py` sur la variation journalière logarithmique
  `ln(taux_j / taux_j-1)` de chaque taux de change BCE, entre deux jours publiés
  consécutifs. 38 devises ont un score.

### Résultats

Les 10 devises avec le plus d'atypiques selon la MAD :

| Devise | Variations | Atypiques (classique) | Atypiques (MAD) | Communs |
|---|---|---|---|---|
| LVL | 3841 | 89 | 910 | 89 |
| RON | 5485 | 124 | 506 | 124 |
| CZK | 7149 | 124 | 322 | 124 |
| SIT | 2048 | 47 | 306 | 47 |
| CHF | 7149 | 87 | 279 | 87 |
| CYP | 2303 | 31 | 276 | 31 |
| DKK | 7149 | 122 | 256 | 122 |
| HUF | 7149 | 110 | 242 | 110 |
| MTL | 2303 | 49 | 239 | 49 |
| PLN | 7149 | 117 | 227 | 117 |

Sensibilité du seuil MAD, sur les 38 devises (le classique signale 2 900 variations à `|z| > 3`) :

| Seuil MAD | Variations signalées |
|---|---|
| 3,0 | 9 929 |
| 3,5 | 6 975 |
| 5,0 | 2 874 |

### Conclusions

- **La MAD signale plus de variations que le z-score classique** (6 975 contre 2 900 aux
  seuils conventionnels). Dans les 10 devises du tableau, tous les atypiques du classique
  sont aussi signalés par la MAD (colonne « Communs »).
- **Cela ne prouve pas que la MAD détecte mieux** : il n'y a pas de vérité de terrain. Une
  hypothèse non vérifiée : les variations de change ont des queues épaisses, donc la MAD,
  plus petite que l'écart-type, signale davantage de points avec un seuil de même type.
- **Le nombre de signalements dépend fortement du seuil** : de 9 929 à 2 874 selon que le
  seuil MAD passe de 3,0 à 5,0. Le seuil de 3,5 est une convention, il n'est pas calibré
  sur nos données. Un seuil proche de 5,0 donne un total comparable à celui du classique
  (2 874 contre 2 900), sans que les deux ensembles soient forcément les mêmes dates.
- **Les devises en tête (LVL, SIT, CYP, MTL) sont des devises disparues**, dont les séries
  s'arrêtent à l'adoption de l'euro. Hypothèse non vérifiée : leur volatilité change de
  régime à l'approche de l'adoption de l'euro, ce qui gonfle les signalements.
- **Trois devises n'ont pas de score** : BGN (6 514 variations), EEK (3 073) et LTL
  (4 096). Leur MAD est nulle, donc plus de la moitié des variations sont nulles.
  Hypothèse non vérifiée : ces devises sont arrimées à l'euro.

### Cas de la MAD nulle : nombre d'ISIN par émetteur

Sur 17 430 émetteurs FIRDS, 82,94 % ont un seul ISIN. La médiane vaut 1, la MAD est nulle
et `modified_zscores` lève une `ValueError`, ce qui est voulu : aucun score honnête
n'existe quand plus de la moitié des valeurs sont identiques. Conséquence : la MAD ne
convient pas à cette grandeur telle quelle. Une alternative (travailler sur une autre
grandeur, ou exclure les émetteurs à un seul instrument) reste à décider et n'est pas
implémentée.

## 5. Limites

- Mesures faites sur les échantillons du dépôt, pas sur le jeu complet.
- Une seule machine, 3 exécutions par méthode.
- Les temps de l'ordre de 0,01 s sont proches du bruit de mesure.
- La variation de change est calculée entre deux jours publiés consécutifs : les écarts de
  plusieurs jours (week-ends, jours de fermeture TARGET) entrent dans la mesure.
- Aucune vérité de terrain pour juger les signalements : aucune date signalée n'a été
  rapprochée d'un événement connu.
- Les seuils de 3 et 3,5 sont des conventions de la littérature, pas calibrés ici.
