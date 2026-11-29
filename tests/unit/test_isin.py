"""Tests de la validation des ISIN (spécification : docs/journal.md)."""

from dataclasses import FrozenInstanceError, dataclass

import pytest

from refdata.identifiers import (
    IsinFailure,
    IsinValidation,
    IsinWarning,
    is_valid_isin,
    validate_isin,
)

pytestmark = pytest.mark.unit


@dataclass(frozen=True)
class Case:
    """Un cas de test : une entrée et le résultat attendu."""

    name: str
    raw: str
    valid: bool
    failures: frozenset[IsinFailure]
    warnings: frozenset[IsinWarning]
    normalized: str


NO_FAILURES: frozenset[IsinFailure] = frozenset()
NO_WARNINGS: frozenset[IsinWarning] = frozenset()

CASES: tuple[Case, ...] = (
    Case(
        name="ISIN reel US",
        raw="US0378331005",
        valid=True,
        failures=NO_FAILURES,
        warnings=NO_WARNINGS,
        normalized="US0378331005",
    ),
    Case(
        name="ISIN reel US second",
        raw="US5949181045",
        valid=True,
        failures=NO_FAILURES,
        warnings=NO_WARNINGS,
        normalized="US5949181045",
    ),
    Case(
        name="ISIN reel GB",
        raw="GB0002634946",
        valid=True,
        failures=NO_FAILURES,
        warnings=NO_WARNINGS,
        normalized="GB0002634946",
    ),
    Case(
        name="ISIN reel DE",
        raw="DE000BAY0017",
        valid=True,
        failures=NO_FAILURES,
        warnings=NO_WARNINGS,
        normalized="DE000BAY0017",
    ),
    Case(
        name="ISIN reel FR",
        raw="FR0000120271",
        valid=True,
        failures=NO_FAILURES,
        warnings=NO_WARNINGS,
        normalized="FR0000120271",
    ),
    Case(
        name="ISIN reel AU",
        raw="AU0000XVGZA3",
        valid=True,
        failures=NO_FAILURES,
        warnings=NO_WARNINGS,
        normalized="AU0000XVGZA3",
    ),
    Case(
        name="prefixe special XS",
        raw="XS2647979181",
        valid=True,
        failures=NO_FAILURES,
        warnings=NO_WARNINGS,
        normalized="XS2647979181",
    ),
    Case(
        name="prefixe special EU",
        raw="EU000A3K4DS6",
        valid=True,
        failures=NO_FAILURES,
        warnings=NO_WARNINGS,
        normalized="EU000A3K4DS6",
    ),
    Case(
        name="prefixe invente de forme correcte",
        raw="ZZ0000000008",
        valid=True,
        failures=NO_FAILURES,
        warnings=NO_WARNINGS,
        normalized="ZZ0000000008",
    ),
    Case(
        name="minuscules",
        raw="us0378331005",
        valid=True,
        failures=NO_FAILURES,
        warnings=frozenset({IsinWarning.CASE_CORRECTED}),
        normalized="US0378331005",
    ),
    Case(
        name="casse mixte",
        raw="Us0378331005",
        valid=True,
        failures=NO_FAILURES,
        warnings=frozenset({IsinWarning.CASE_CORRECTED}),
        normalized="US0378331005",
    ),
    Case(
        name="espaces aux bords",
        raw=" US0378331005 ",
        valid=True,
        failures=NO_FAILURES,
        warnings=frozenset({IsinWarning.WHITESPACE_REMOVED}),
        normalized="US0378331005",
    ),
    Case(
        name="espaces a l'interieur",
        raw="US037833 1005",
        valid=True,
        failures=NO_FAILURES,
        warnings=frozenset({IsinWarning.WHITESPACE_REMOVED}),
        normalized="US0378331005",
    ),
    Case(
        name="tabulation et saut de ligne",
        raw="\tUS0378331005\n",
        valid=True,
        failures=NO_FAILURES,
        warnings=frozenset({IsinWarning.WHITESPACE_REMOVED}),
        normalized="US0378331005",
    ),
    Case(
        name="espace insecable",
        raw="\u00a0US0378331005",
        valid=True,
        failures=NO_FAILURES,
        warnings=frozenset({IsinWarning.WHITESPACE_REMOVED}),
        normalized="US0378331005",
    ),
    Case(
        name="casse et espaces",
        raw=" us0378331005 ",
        valid=True,
        failures=NO_FAILURES,
        warnings=frozenset({IsinWarning.CASE_CORRECTED, IsinWarning.WHITESPACE_REMOVED}),
        normalized="US0378331005",
    ),
    Case(
        name="cle fausse",
        raw="US0378331004",
        valid=False,
        failures=frozenset({IsinFailure.INVALID_CHECK_DIGIT}),
        warnings=NO_WARNINGS,
        normalized="US0378331004",
    ),
    Case(
        name="cle non numerique",
        raw="US037833100A",
        valid=False,
        failures=frozenset({IsinFailure.INVALID_CHECK_DIGIT}),
        warnings=NO_WARNINGS,
        normalized="US037833100A",
    ),
    Case(
        name="minuscules et cle fausse",
        raw="us0378331004",
        valid=False,
        failures=frozenset({IsinFailure.INVALID_CHECK_DIGIT}),
        warnings=frozenset({IsinWarning.CASE_CORRECTED}),
        normalized="US0378331004",
    ),
    Case(
        name="longueur 11",
        raw="US037833100",
        valid=False,
        failures=frozenset({IsinFailure.WRONG_LENGTH}),
        warnings=NO_WARNINGS,
        normalized="US037833100",
    ),
    Case(
        name="longueur 13",
        raw="US03783310050",
        valid=False,
        failures=frozenset({IsinFailure.WRONG_LENGTH}),
        warnings=NO_WARNINGS,
        normalized="US03783310050",
    ),
    Case(
        name="espaces et longueur",
        raw=" US037833100 ",
        valid=False,
        failures=frozenset({IsinFailure.WRONG_LENGTH}),
        warnings=frozenset({IsinWarning.WHITESPACE_REMOVED}),
        normalized="US037833100",
    ),
    Case(
        name="chaine vide",
        raw="",
        valid=False,
        failures=frozenset({IsinFailure.WRONG_LENGTH}),
        warnings=NO_WARNINGS,
        normalized="",
    ),
    Case(
        name="espaces seulement",
        raw="   ",
        valid=False,
        failures=frozenset({IsinFailure.WRONG_LENGTH}),
        warnings=frozenset({IsinWarning.WHITESPACE_REMOVED}),
        normalized="",
    ),
    Case(
        name="caractere interdit",
        raw="US0378331_05",
        valid=False,
        failures=frozenset({IsinFailure.FORBIDDEN_CHARACTERS}),
        warnings=NO_WARNINGS,
        normalized="US0378331_05",
    ),
    Case(
        name="prefixe contenant un chiffre",
        raw="1S0378331005",
        valid=False,
        failures=frozenset({IsinFailure.INVALID_PREFIX_FORMAT}),
        warnings=NO_WARNINGS,
        normalized="1S0378331005",
    ),
    Case(
        name="cumul longueur et prefixe",
        raw="1S037833100",
        valid=False,
        failures=frozenset({IsinFailure.WRONG_LENGTH, IsinFailure.INVALID_PREFIX_FORMAT}),
        warnings=NO_WARNINGS,
        normalized="1S037833100",
    ),
)
CASE_IDS = [case.name for case in CASES]


@pytest.mark.parametrize("case", CASES, ids=CASE_IDS)
def test_validation_matches_expected_result(case: Case) -> None:
    result = validate_isin(case.raw)
    assert result.valid == case.valid
    assert result.failures == case.failures
    assert result.warnings == case.warnings
    assert result.normalized == case.normalized


@pytest.mark.parametrize("case", CASES, ids=CASE_IDS)
def test_received_value_is_never_modified(case: Case) -> None:
    assert validate_isin(case.raw).received == case.raw


@pytest.mark.parametrize("case", CASES, ids=CASE_IDS)
def test_valid_is_true_only_without_failures(case: Case) -> None:
    result = validate_isin(case.raw)
    assert result.valid == (not result.failures)


@pytest.mark.parametrize("case", CASES, ids=CASE_IDS)
def test_boolean_helper_matches_detailed_result(case: Case) -> None:
    assert is_valid_isin(case.raw) == validate_isin(case.raw).valid


def test_result_is_immutable() -> None:
    result = IsinValidation(
        received="x",
        normalized="x",
        failures=frozenset(),
        warnings=frozenset(),
    )
    with pytest.raises(FrozenInstanceError):
        result.normalized = "y"  # pyright: ignore[reportAttributeAccessIssue]


def test_enum_values_are_frozen() -> None:
    assert {failure.value for failure in IsinFailure} == {
        "wrong_length",
        "forbidden_characters",
        "invalid_prefix_format",
        "invalid_check_digit",
    }
    assert {warning.value for warning in IsinWarning} == {
        "case_corrected",
        "whitespace_removed",
    }


# --- Propriétés ---------------------------------------------------------


@pytest.mark.parametrize("case", CASES, ids=CASE_IDS)
def test_normalization_is_idempotent(case: Case) -> None:
    first = validate_isin(case.raw)
    second = validate_isin(first.normalized)
    assert second.normalized == first.normalized
    assert second.failures == first.failures
    assert second.warnings == NO_WARNINGS


REAL_ISINS = [case.raw for case in CASES if case.valid and not case.warnings]


@pytest.mark.parametrize("isin", REAL_ISINS, ids=REAL_ISINS)
def test_any_other_check_digit_is_rejected(isin: str) -> None:
    body, real_digit = isin[:-1], isin[-1]
    for digit in "0123456789":
        if digit == real_digit:
            continue
        result = validate_isin(body + digit)
        assert result.failures == frozenset({IsinFailure.INVALID_CHECK_DIGIT}), (
            f"{body}{digit} should only fail on the check digit"
        )


# --- Unicode ------------------------------------------------------------

NON_ASCII_ISINS = (
    pytest.param(
        "US\uff10\uff13\uff17\uff18\uff13\uff13\uff11\uff10\uff10\uff15",
        id="chiffres pleine largeur",
    ),
    pytest.param(
        "US\u0660\u0663\u0667\u0668\u0663\u0663\u0661\u0660\u0660\u0665",
        id="chiffres arabo-indiens",
    ),
    pytest.param("US037833100\u00c9", id="lettre accentuee"),
)


@pytest.mark.parametrize("raw", NON_ASCII_ISINS)
def test_non_ascii_characters_are_forbidden(raw: str) -> None:
    result = validate_isin(raw)
    assert result.failures == frozenset({IsinFailure.FORBIDDEN_CHARACTERS})
    assert not result.valid
