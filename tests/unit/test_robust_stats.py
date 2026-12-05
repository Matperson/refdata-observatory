"""Tests de refdata.robust_stats."""

import pytest

from refdata.robust_stats import (
    MODIFIED_Z_SCALE,
    mad,
    modified_zscores,
    outlier_indices,
)


def test_mad_known_value() -> None:
    # médiane = 3 ; écarts = 2, 1, 0, 1, 2 ; médiane des écarts = 1
    assert mad([1, 2, 3, 4, 5]) == 1


def test_mad_ignores_extreme_value() -> None:
    # une valeur extrême ne bouge presque pas la MAD
    assert mad([1, 2, 3, 4, 5]) == mad([1, 2, 3, 4, 5_000])


def test_mad_empty_raises() -> None:
    with pytest.raises(ValueError):
        mad([])


def test_modified_zscores_known_values() -> None:
    scores = modified_zscores([1, 2, 3, 4, 5])
    assert scores[2] == 0
    assert scores[4] == pytest.approx(MODIFIED_Z_SCALE * 2)
    assert scores[0] == pytest.approx(-MODIFIED_Z_SCALE * 2)


def test_modified_zscores_zero_mad_raises() -> None:
    with pytest.raises(ValueError):
        modified_zscores([1, 1, 1, 1, 9])


def test_outlier_detected() -> None:
    values = [10, 11, 9, 10, 12, 10, 11, 500]
    assert outlier_indices(values) == [7]


def test_no_outlier_in_regular_series() -> None:
    assert outlier_indices([10, 11, 9, 10, 12, 10, 11, 9]) == []


def test_threshold_is_strict_and_adjustable() -> None:
    values = [1, 2, 3, 4, 5]
    # |z| maximal = 0,6745 * 2 = 1,349
    assert outlier_indices(values, threshold=1.0) == [0, 4]
    assert outlier_indices(values, threshold=1.349) == []
