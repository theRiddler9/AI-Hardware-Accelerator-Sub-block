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
    # Generate exactly 256 vectors to completely fill the Verilog testbench arrays
    # (which are dimensioned to 256) and avoid any uninitialized 'X' (red) signals.
    x_vals = np.linspace(-8.0, 7.999, 256)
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
