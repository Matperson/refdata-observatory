"""Tests de la validation des LEI (ISO 17442).

Les valeurs valides sont construites pour les tests (clé de contrôle calculée), ce ne sont pas des
identifiants réels.
"""

import pytest

from refdata.identifiers import LeiFailure, LeiWarning, is_valid_lei, validate_lei

VALID_LEI = "TESTLEIFORREFDATA017"


@pytest.mark.parametrize(
    "lei",
    [VALID_LEI, "00000000000000000098", "ABCDEFGHIJKLMNOPQR30"],
)
def test_lei_valide(lei: str) -> None:
    result = validate_lei(lei)
    assert result.valid
    assert result.failures == frozenset()
    assert result.warnings == frozenset()
    assert is_valid_lei(lei)


def test_lei_cle_de_controle_fausse() -> None:
    result = validate_lei("TESTLEIFORREFDATA018")
    assert not result.valid
    assert result.failures == {LeiFailure.INVALID_CHECK_DIGIT}


def test_lei_cle_non_numerique() -> None:
    # 18 caractères valides suivis de deux lettres : la clé doit être faite de deux chiffres
    result = validate_lei("TESTLEIFORREFDATA0AB")
    assert result.failures == {LeiFailure.INVALID_CHECK_DIGIT}


@pytest.mark.parametrize("lei", ["", "TESTLEIFORREFDATA01", "TESTLEIFORREFDATA0170"])
def test_lei_longueur_incorrecte(lei: str) -> None:
    assert LeiFailure.WRONG_LENGTH in validate_lei(lei).failures


def test_lei_caracteres_interdits() -> None:
    result = validate_lei("TESTLEIFORREFDATA-17")
    assert result.failures == {LeiFailure.FORBIDDEN_CHARACTERS}


def test_lei_normalisation_avertit_sans_echouer() -> None:
    result = validate_lei(" testleiforrefdata017 ")
    assert result.valid
    assert result.normalized == VALID_LEI
    assert result.warnings == {LeiWarning.WHITESPACE_REMOVED, LeiWarning.CASE_CORRECTED}
    assert result.received == " testleiforrefdata017 "


def test_lei_un_echec_n_en_masque_pas_un_autre() -> None:
    # trop court et caractère interdit : les deux raisons sont rapportées
    result = validate_lei("TEST-LEI")
    assert result.failures == {LeiFailure.WRONG_LENGTH, LeiFailure.FORBIDDEN_CHARACTERS}
