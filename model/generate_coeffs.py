"""
STEP 3 — Freeze test vectors for RTL verification.

Writes data/test_vectors/vectors.csv (hex in / hex out) so the Verilog
testbench (hardware/sim/tb_sigmoid_pwl.v) has a bit-exact ground truth
to check against — no guessing whether a mismatch is a rounding
difference or a real RTL bug.
"""
import csv
from pathlib import Path
import numpy as np
from fixed_point_model import float_to_fixed, plan_pwl_fixed

PROJECT_ROOT = Path(__file__).resolve().parent.parent
OUT_PATH = PROJECT_ROOT / "data" / "test_vectors" / "vectors.txt"


def main():
    # 0.25 increments exercise all PWL segments; explicit thresholds lock
    # boundary behavior down for bit-exact RTL verification.
    x_vals = np.unique(np.concatenate((
        np.linspace(-6.0, 6.0, 49),
        np.array([-5.0, -2.375, -1.0, 0.0, 1.0, 2.375, 5.0]),
    )))
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    with OUT_PATH.open("w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["x_float", "din_hex", "dout_hex"])
        for x in x_vals:
            din = float_to_fixed(x)
            dout = plan_pwl_fixed(din)
            writer.writerow([f"{x:.4f}", f"{din:04x}", f"{dout:04x}"])
    print(f"Wrote {len(x_vals)} test vectors to {OUT_PATH}")
    print("Feed these into hardware/sim/tb_sigmoid_pwl.v for bit-exact RTL checks.")


if __name__ == "__main__":
    main()
