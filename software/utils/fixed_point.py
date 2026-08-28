"""Shared Q4.12 conversion helpers. Keep in sync with model/fixed_point_model.py."""

Q_FRAC_BITS = 12
Q_ONE = 1 << Q_FRAC_BITS


def float_to_q4_12(val: float) -> int:
    return int(round(val * Q_ONE)) & 0xFFFF


def q4_12_to_float(val: int) -> float:
    if val >= 32768:
        val -= 65536
    return val / Q_ONE
