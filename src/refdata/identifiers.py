"""Validation des identifiants ISIN (ISO 6166), LEI (ISO 17442) et FIGI (norme OMG).

Spécification ISIN : docs/journal.md, entrée du 2026-11-27. Spécification LEI et FIGI : entrée du
2026-12-05.
Aucune exception n'est levée pour une valeur invalide : le résultat la décrit.
"""

import re
from dataclasses import dataclass
from enum import StrEnum

__all__ = [
    "FigiFailure",
    "FigiValidation",
    "FigiWarning",
    "IsinFailure",
    "IsinValidation",
    "IsinWarning",
    "LeiFailure",
    "LeiValidation",
    "LeiWarning",
    "is_valid_figi",
    "is_valid_isin",
    "is_valid_lei",
    "validate_figi",
    "validate_isin",
    "validate_lei",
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


# ---------------------------------------------------------------------------------------------
# LEI (ISO 17442)
# ---------------------------------------------------------------------------------------------

_LEI_LENGTH = 20


class LeiFailure(StrEnum):
    """Raisons pour lesquelles une valeur n'est pas un LEI valide (valeurs stables)."""

    WRONG_LENGTH = "wrong_length"
    FORBIDDEN_CHARACTERS = "forbidden_characters"
    INVALID_CHECK_DIGIT = "invalid_check_digit"


class LeiWarning(StrEnum):
    """Écarts de forme corrigés pendant la validation (valeurs stables)."""

    CASE_CORRECTED = "case_corrected"
    WHITESPACE_REMOVED = "whitespace_removed"


@dataclass(frozen=True, slots=True)
class LeiValidation:
    """Résultat détaillé de la validation d'une valeur."""

    received: str
    normalized: str
    failures: frozenset[LeiFailure]
    warnings: frozenset[LeiWarning]

    @property
    def valid(self) -> bool:
        """Vrai si et seulement si aucune raison d'échec n'est présente."""
        return not self.failures


def _has_valid_lei_check_digits(lei: str) -> bool:
    # les deux derniers caractères sont les chiffres de contrôle
    if not lei[-2:].isdigit():
        return False
    # lettres -> nombres (A=10 ... Z=35), puis le nombre entier modulo 97 doit valoir 1
    return int("".join(str(int(c, 36)) for c in lei)) % 97 == 1


def validate_lei(value: str) -> LeiValidation:
    """Normalise puis valide une valeur, et décrit le résultat."""
    stripped = _WHITESPACE.sub("", value)
    normalized = stripped.upper()

    warnings: set[LeiWarning] = set()
    if value != stripped:
        warnings.add(LeiWarning.WHITESPACE_REMOVED)
    if normalized != stripped:
        warnings.add(LeiWarning.CASE_CORRECTED)

    failures: set[LeiFailure] = set()
    if len(normalized) != _LEI_LENGTH:
        failures.add(LeiFailure.WRONG_LENGTH)
    if not _ALLOWED_CHARACTERS.fullmatch(normalized):
        failures.add(LeiFailure.FORBIDDEN_CHARACTERS)
    if not failures and not _has_valid_lei_check_digits(normalized):
        failures.add(LeiFailure.INVALID_CHECK_DIGIT)

    return LeiValidation(
        received=value,
        normalized=normalized,
        failures=frozenset(failures),
        warnings=frozenset(warnings),
    )


def is_valid_lei(value: str) -> bool:
    """Indique si une valeur est un LEI valide, sans le détail."""
    return validate_lei(value).valid


# ---------------------------------------------------------------------------------------------
# FIGI (norme OMG ; règles de la FAQ OpenFIGI)
# ---------------------------------------------------------------------------------------------

_FIGI_LENGTH = 12
_FIGI_PREFIXES = frozenset({"BB", "KK"})
_VOWELS = frozenset("AEIOU")


class FigiFailure(StrEnum):
    """Raisons pour lesquelles une valeur n'est pas un FIGI valide (valeurs stables)."""

    WRONG_LENGTH = "wrong_length"
    FORBIDDEN_CHARACTERS = "forbidden_characters"
    INVALID_PREFIX = "invalid_prefix"
    INVALID_THIRD_CHARACTER = "invalid_third_character"
    CONTAINS_VOWEL = "contains_vowel"
    INVALID_CHECK_DIGIT = "invalid_check_digit"


class FigiWarning(StrEnum):
    """Écarts de forme corrigés pendant la validation (valeurs stables)."""

    CASE_CORRECTED = "case_corrected"
    WHITESPACE_REMOVED = "whitespace_removed"


@dataclass(frozen=True, slots=True)
class FigiValidation:
    """Résultat détaillé de la validation d'une valeur."""

    received: str
    normalized: str
    failures: frozenset[FigiFailure]
    warnings: frozenset[FigiWarning]

    @property
    def valid(self) -> bool:
        """Vrai si et seulement si aucune raison d'échec n'est présente."""
        return not self.failures


def _has_valid_figi_check_digit(figi: str) -> bool:
    # le 12e caractère est la clé, c'est un chiffre
    if not figi[-1].isdigit():
        return False
    # « Modulus 10 Double Add Double » : lettres -> nombres (A=10 ...), en partant de la droite
    # on double une valeur sur deux (la 2e en partant de la droite des 11 premiers), on additionne
    # les chiffres de chaque résultat ; clé = (10 - somme % 10) % 10
    total = 0
    for position, char in enumerate(reversed(figi[:-1]), start=1):
        value = int(char, 36)
        if position % 2 == 0:
            value *= 2
        total += sum(int(d) for d in str(value))
    return (10 - total % 10) % 10 == int(figi[-1])


def validate_figi(value: str) -> FigiValidation:
    """Normalise puis valide une valeur, et décrit le résultat."""
    stripped = _WHITESPACE.sub("", value)
    normalized = stripped.upper()

    warnings: set[FigiWarning] = set()
    if value != stripped:
        warnings.add(FigiWarning.WHITESPACE_REMOVED)
    if normalized != stripped:
        warnings.add(FigiWarning.CASE_CORRECTED)

    failures: set[FigiFailure] = set()
    length = len(normalized)
    if length != _FIGI_LENGTH:
        failures.add(FigiFailure.WRONG_LENGTH)
    if not _ALLOWED_CHARACTERS.fullmatch(normalized):
        failures.add(FigiFailure.FORBIDDEN_CHARACTERS)
    if length >= 2 and normalized[:2] not in _FIGI_PREFIXES:
        failures.add(FigiFailure.INVALID_PREFIX)
    if length >= 3 and normalized[2] != "G":
        failures.add(FigiFailure.INVALID_THIRD_CHARACTER)
    if any(c in _VOWELS for c in normalized[3:11]):
        failures.add(FigiFailure.CONTAINS_VOWEL)
    if not failures and not _has_valid_figi_check_digit(normalized):
        failures.add(FigiFailure.INVALID_CHECK_DIGIT)

    return FigiValidation(
        received=value,
        normalized=normalized,
        failures=frozenset(failures),
        warnings=frozenset(warnings),
    )


def is_valid_figi(value: str) -> bool:
    """Indique si une valeur est un FIGI valide, sans le détail."""
    return validate_figi(value).valid
