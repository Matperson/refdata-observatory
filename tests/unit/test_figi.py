"""Tests de la validation des FIGI (norme OMG, règles de la FAQ OpenFIGI).

Les valeurs valides sont construites pour les tests (clé de contrôle calculée), ce ne sont pas des
identifiants réels. BBG000023332 : le FIGI valide BBG000023331 dont on a modifié la clé de contrôle
passe la forme mais pas la clé.
"""

import pytest

from refdata.identifiers import FigiFailure, FigiWarning, is_valid_figi, validate_figi

VALID_FIGI = "BBG000023331"


@pytest.mark.parametrize("figi", [VALID_FIGI, "KKG000023331"])
def test_figi_valide(figi: str) -> None:
    result = validate_figi(figi)
    assert result.valid, result.failures
    assert result.warnings == frozenset()
    assert is_valid_figi(figi)


def test_figi_cle_de_controle_fausse_passe_la_forme() -> None:
    result = validate_figi("BBG000023332")
    assert result.failures == {FigiFailure.INVALID_CHECK_DIGIT}


def test_figi_cle_non_numerique() -> None:
    result = validate_figi("BBG00002333B")
    assert result.failures == {FigiFailure.INVALID_CHECK_DIGIT}


@pytest.mark.parametrize("figi", ["", "BBG00002333", "BBG0000233310"])
def test_figi_longueur_incorrecte(figi: str) -> None:
    assert FigiFailure.WRONG_LENGTH in validate_figi(figi).failures


def test_figi_caracteres_interdits() -> None:
    assert FigiFailure.FORBIDDEN_CHARACTERS in validate_figi("BBG0000-3331").failures


def test_figi_prefixe_incorrect() -> None:
    result = validate_figi("XXG000023331")
    assert result.failures == {FigiFailure.INVALID_PREFIX}


def test_figi_troisieme_caractere_incorrect() -> None:
    result = validate_figi("BBX000023331")
    assert result.failures == {FigiFailure.INVALID_THIRD_CHARACTER}


def test_figi_voyelle_en_positions_4_a_11() -> None:
    result = validate_figi("BBG00A023331")
    assert result.failures == {FigiFailure.CONTAINS_VOWEL}


def test_figi_voyelle_a_la_cle_ou_au_prefixe_n_est_pas_signalee_comme_voyelle() -> None:
    # la règle porte sur les positions 4 à 11 seulement
    assert FigiFailure.CONTAINS_VOWEL not in validate_figi("BBG00002333A").failures


def test_figi_normalisation_avertit_sans_echouer() -> None:
    result = validate_figi(" bbg000023331 ")
    assert result.valid
    assert result.normalized == VALID_FIGI
    assert result.warnings == {FigiWarning.WHITESPACE_REMOVED, FigiWarning.CASE_CORRECTED}
