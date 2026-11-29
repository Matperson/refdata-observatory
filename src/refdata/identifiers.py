"""Validation des identifiants ISIN (ISO 6166).

Spécification : docs/journal.md, entrée du 2026-11-27.
Aucune exception n'est levée pour une valeur invalide : le résultat la décrit.
"""

import re
from dataclasses import dataclass
from enum import StrEnum

__all__ = [
    "IsinFailure",
    "IsinValidation",
    "IsinWarning",
    "is_valid_isin",
    "validate_isin",
]

_WHITESPACE = re.compile(r"\s")
_VALID_PREFIX = re.compile(r"^[A-Z]{2}")
_ALLOWED_CHARACTERS = re.compile(r"[A-Z0-9]*")


class IsinFailure(StrEnum):
    """Raisons pour lesquelles une valeur n'est pas un ISIN valide (valeurs stables)."""

    WRONG_LENGTH = "wrong_length"
    FORBIDDEN_CHARACTERS = "forbidden_characters"
    INVALID_PREFIX_FORMAT = "invalid_prefix_format"
    INVALID_CHECK_DIGIT = "invalid_check_digit"


class IsinWarning(StrEnum):
    """Écarts de forme corrigés pendant la validation (valeurs stables)."""

    CASE_CORRECTED = "case_corrected"
    WHITESPACE_REMOVED = "whitespace_removed"


@dataclass(frozen=True, slots=True)
class IsinValidation:
    """Résultat détaillé de la validation d'une valeur."""

    received: str
    normalized: str
    failures: frozenset[IsinFailure]
    warnings: frozenset[IsinWarning]

    @property
    def valid(self) -> bool:
        """Vrai si et seulement si aucune raison d'échec n'est présente."""
        return not self.failures


def _has_valid_check_digit(isin: str) -> bool:
    # check préalable du dernier caractère - doit être un chiffre
    if not isin[-1].isdigit():
        return False

    # algorithme de Luhn
    # conversion en int avec transformation lettre en chiffres (A=10 ... Z=35)
    digit_str = "".join(str(int(c, 36)) for c in isin)
    digits = [int(d) for d in digit_str]

    checksum = 0
    rev_digits = digits[::-1]

    # iteration liste digit inversée pour commencer par la droite de la chaine
    for i, d in enumerate(rev_digits):
        # double un chiffre sur 2
        value = d * 2 if i % 2 == 1 else d
        if value > 9:
            value -= 9
        checksum += value

    # pour être valide checksum doit être un multiple de 10
    return checksum % 10 == 0


def validate_isin(value: str) -> IsinValidation:
    """Normalise puis valide une valeur, et décrit le résultat."""
    stripped = _WHITESPACE.sub("", value)
    normalized = stripped.upper()

    warnings: set[IsinWarning] = set()
    if value != stripped:
        warnings.add(IsinWarning.WHITESPACE_REMOVED)
    if normalized != stripped:
        warnings.add(IsinWarning.CASE_CORRECTED)

    failures: set[IsinFailure] = set()
    length = len(normalized)
    if length != 12:
        failures.add(IsinFailure.WRONG_LENGTH)
    if length >= 2 and not _VALID_PREFIX.match(normalized):
        failures.add(IsinFailure.INVALID_PREFIX_FORMAT)
    if not _ALLOWED_CHARACTERS.fullmatch(normalized):
        failures.add(IsinFailure.FORBIDDEN_CHARACTERS)
    if not failures and not _has_valid_check_digit(normalized):
        failures.add(IsinFailure.INVALID_CHECK_DIGIT)

    return IsinValidation(
        received=value,
        normalized=normalized,
        failures=frozenset(failures),
        warnings=frozenset(warnings),
    )


def is_valid_isin(value: str) -> bool:
    """Indique si une valeur est un ISIN valide, sans le détail."""
    return validate_isin(value).valid
