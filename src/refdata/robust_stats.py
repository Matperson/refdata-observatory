"""Statistiques robustes : MAD et z-score modifié.

Le z-score classique ``(x - moyenne) / écart-type`` est lui-même déformé par les
valeurs aberrantes qu'il cherche à détecter. Le z-score modifié remplace la moyenne
par la médiane et l'écart-type par la MAD (écart absolu médian), deux mesures qui
résistent aux valeurs extrêmes.

Convention retenue (Iglewicz et Hoaglin, 1993) :

    z_modifié = 0,6745 * (x - médiane) / MAD

Le coefficient 0,6745 rend la MAD comparable à un écart-type pour des données
normales. Une valeur est jugée atypique quand ``|z_modifié| > 3,5``. Ce seuil est une
convention de la littérature, pas un résultat mesuré sur nos données.
"""

from collections.abc import Sequence
from statistics import median

MODIFIED_Z_SCALE = 0.6745
DEFAULT_THRESHOLD = 3.5

__all__ = [
    "DEFAULT_THRESHOLD",
    "MODIFIED_Z_SCALE",
    "mad",
    "modified_zscores",
    "outlier_indices",
]


def mad(values: Sequence[float]) -> float:
    """Écart absolu médian : médiane de ``|x - médiane(x)|``.

    Lève ``ValueError`` si la séquence est vide.
    """
    if not values:
        raise ValueError("MAD undefined for an empty sequence")
    centre = median(values)
    return median([abs(v - centre) for v in values])


def modified_zscores(values: Sequence[float]) -> list[float]:
    """Z-score modifié de chaque valeur.

    Lève ``ValueError`` si la MAD est nulle (plus de la moitié des valeurs sont
    identiques) : la division serait impossible et aucun score honnête n'existe.
    """
    dispersion = mad(values)
    if dispersion == 0:
        raise ValueError("MAD is zero: more than half of the values are identical")
    centre = median(values)
    return [MODIFIED_Z_SCALE * (v - centre) / dispersion for v in values]


def outlier_indices(values: Sequence[float], threshold: float = DEFAULT_THRESHOLD) -> list[int]:
    """Positions des valeurs dont ``|z_modifié|`` dépasse strictement ``threshold``."""
    scores = modified_zscores(values)
    return [i for i, score in enumerate(scores) if abs(score) > threshold]
