"""
STEP 3 — Freeze test vectors for RTL verification.

Writes data/test_vectors/vectors.csv (hex in / hex out) so the Verilog
testbench (hardware/sim/tb_sigmoid_pwl.v) has a bit-exact ground truth
to check against — no guessing whether a mismatch is a rounding
difference or a real RTL bug.
"""
import csv
import os
import numpy as np
from fixed_point_model import float_to_fixed, plan_pwl_fixed

OUT_PATH = os.path.join("..", "data", "test_vectors", "vectors.csv")


def main():
    x_vals = np.linspace(-6, 6, 49)
    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    with open(OUT_PATH, "w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["x_float", "din_hex", "dout_hex"])
        for x in x_vals:
            din = float_to_fixed(x)
            dout = plan_pwl_fixed(din)
            writer.writerow([f"{x:.4f}", f"{din:04x}", f"{dout:04x}"])
    print(f"Wrote test vectors to {OUT_PATH}")
    print("Feed these into hardware/sim/tb_sigmoid_pwl.v for bit-exact RTL checks.")


if __name__ == "__main__":
    main()
