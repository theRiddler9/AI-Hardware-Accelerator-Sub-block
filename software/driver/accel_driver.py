"""
STEP 8 — PYNQ driver. Run this ON THE BOARD inside a Jupyter notebook
(software/notebooks/01_bringup.ipynb), not on your laptop — `pynq.Overlay`
only works on the PYNQ-Z2 itself.

Usage:
    from accel_driver import SigmoidAccelerator
    acc = SigmoidAccelerator("/home/xilinx/jupyter_notebooks/overlay/design.bit")
    acc.compute(1.5)   # -> float
"""
import sys
import os

sys.path.append(os.path.join(os.path.dirname(__file__), "..", "utils"))
from fixed_point import float_to_q4_12, q4_12_to_float  # noqa: E402

# Register offsets — must match docs/register_map.md
REG_INPUT  = 0x00
REG_OUTPUT = 0x04
REG_STATUS = 0x08


class SigmoidAccelerator:
    def __init__(self, bitfile_path: str, ip_name: str = "axi_lite_wrapper_0"):
        from pynq import Overlay  # imported lazily so this file can be
                                    # linted/tested off-board too
        self.overlay = Overlay(bitfile_path)
        self.ip = getattr(self.overlay, ip_name)

    def compute(self, x: float, poll_valid: bool = True, timeout_cycles: int = 1000) -> float:
        q_val = float_to_q4_12(x)
        # bit 16 = start
        self.ip.write(REG_INPUT, q_val | (1 << 16))

        if poll_valid:
            for _ in range(timeout_cycles):
                status = self.ip.read(REG_STATUS)
                if status & 0x1:  # valid bit
                    break
            else:
                raise TimeoutError("Accelerator did not assert valid in time")

        raw = self.ip.read(REG_OUTPUT)
        return q4_12_to_float(raw & 0xFFFF)

    def compute_batch(self, x_list):
        return [self.compute(x) for x in x_list]


if __name__ == "__main__":
    # This block only runs meaningfully ON the PYNQ board.
    acc = SigmoidAccelerator("/home/xilinx/jupyter_notebooks/overlay/design.bit")
    for x in [-4, -1, 0, 1, 4]:
        print(x, "->", acc.compute(x))
