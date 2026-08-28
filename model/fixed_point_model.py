"""
STEP 2 — Fixed-point / hardware-shape model.

This mirrors EXACTLY what the Verilog will do: same thresholds, same
shift amounts, same additive constants, same Q4.12 rounding. If this
model's error vs. float_model.py is acceptable, the RTL (step 4) has
no excuse to disagree — any mismatch there is a hardware bug, not an
algorithm limitation.
"""
import numpy as np
from float_model import golden_function

Q_FRAC_BITS = 12
Q_ONE = 1 << Q_FRAC_BITS  # 4096


def float_to_fixed(x: float) -> int:
    """Q4.12 signed 16-bit."""
    return int(round(x * Q_ONE)) & 0xFFFF


def fixed_to_float(x: int) -> float:
    if x >= 32768:
        x -= 65536
    return x / Q_ONE


def plan_pwl_fixed(x_fixed: int) -> int:
    """
    Piecewise-linear approximation of sigmoid, hardware-shape (shifts + adds).
    Mirrors hardware/src/core/sigmoid_pwl.v exactly — keep these two in sync.
    """
    sign = 1 if x_fixed >= 32768 else 0
    abs_x = (65536 - x_fixed) if sign else x_fixed
    abs_x &= 0xFFFF

    if abs_x >= 0x5000:          # |x| >= 5.0
        y_pos = 0x1000            # 1.0
    elif abs_x >= 0x2600:        # |x| >= 2.375  -> y = x/32 + 0.84375
        y_pos = (abs_x >> 5) + 3456
    elif abs_x >= 0x1000:        # |x| >= 1.0    -> y = x/8 + 0.625
        y_pos = (abs_x >> 3) + 2560
    else:                         # |x| < 1.0     -> y = x/4 + 0.5
        y_pos = (abs_x >> 2) + 2048

    result = (0x1000 - y_pos) if sign else y_pos
    return result & 0xFFFF


if __name__ == "__main__":
    x_vals = np.linspace(-6, 6, 25)
    max_err = 0.0
    for x in x_vals:
        y_true = golden_function(x)
        y_hw = fixed_to_float(plan_pwl_fixed(float_to_fixed(x)))
        err = abs(y_true - y_hw)
        max_err = max(max_err, err)
        print(f"x={x:+.3f}  true={y_true:.5f}  fixed_model={y_hw:.5f}  err={err:.5f}")
    print(f"\nMax absolute error: {max_err:.5f}")
    print("If this is too large for your use case, add more PWL segments")
    print("or widen Q_FRAC_BITS before writing any Verilog.")
