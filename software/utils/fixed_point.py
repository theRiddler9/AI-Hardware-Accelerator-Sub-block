"""Shared Q4.12 conversion helpers; mirrors model/fixed_point_model.py."""

Q_FRAC_BITS = 12
Q_ONE = 1 << Q_FRAC_BITS
Q_TOTAL_BITS = 16
Q_MASK = (1 << Q_TOTAL_BITS) - 1
Q_MIN = -8.0
Q_MAX = 0x7FFF / Q_ONE


def float_to_q4_12(val: float) -> int:
    """Encode a representable float as an unsigned 16-bit Q4.12 word."""
    val = float(val)
    if not Q_MIN <= val <= Q_MAX:
        raise ValueError(f"{val} is outside the Q4.12 range [{Q_MIN}, {Q_MAX}]")
    return int(round(val * Q_ONE)) & Q_MASK


def q4_12_to_float(val: int) -> float:
    """Decode an unsigned 16-bit Q4.12 word (or a wider register value)."""
    val = int(val) & Q_MASK
    if val >= (1 << (Q_TOTAL_BITS - 1)):
        val -= (1 << Q_TOTAL_BITS)
    return val / Q_ONE


# Generic aliases make the shared utility convenient in notebooks.
float_to_fixed = float_to_q4_12
fixed_to_float = q4_12_to_float
