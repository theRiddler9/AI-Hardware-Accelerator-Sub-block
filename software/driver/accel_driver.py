"""
STEP 8 — PYNQ driver. Run this ON THE BOARD inside a Jupyter notebook
(software/notebooks/01_bringup.ipynb), not on your laptop — `pynq.Overlay`
only works on the PYNQ-Z2 itself.

Usage:
    from accel_driver import SigmoidAccelerator
    acc = SigmoidAccelerator("/home/xilinx/jupyter_notebooks/overlay/design.bit")
    acc.compute(1.5)   # -> float
"""
import os
import sys
from typing import Iterable, List

sys.path.append(os.path.join(os.path.dirname(__file__), "..", "utils"))
from fixed_point import float_to_q4_12, q4_12_to_float  # noqa: E402

# Register offsets — must match docs/register_map.md
REG_INPUT  = 0x00
REG_OUTPUT = 0x04
REG_STATUS = 0x08
START_MASK = 1 << 16
STATUS_VALID_MASK = 1 << 0
STATUS_BUSY_MASK = 1 << 1


class SigmoidAccelerator:
    def __init__(self, bitfile_path: str, ip_name: str = "axi_lite_wrapper_0"):
        from pynq import Overlay  # imported lazily so this file can be
                                    # linted/tested off-board too
        self.overlay = Overlay(bitfile_path)
        self.ip = getattr(self.overlay, ip_name)

    def compute(self, x: float, poll_valid: bool = True, timeout_cycles: int = 1000) -> float:
        """Run one Q4.12 sigmoid operation and return its Q4.12-decoded result.

        ``timeout_cycles`` is the number of AXI status reads, not PL clock
        cycles. The PWL core itself completes in two core clocks.
        """
        if timeout_cycles <= 0:
            raise ValueError("timeout_cycles must be positive")
        q_val = float_to_q4_12(x)
        # The wrapper turns this write's bit 16 into a one-clock start pulse.
        self.ip.write(REG_INPUT, q_val | START_MASK)

        if poll_valid:
            for _ in range(timeout_cycles):
                status = self.ip.read(REG_STATUS)
                if status & STATUS_VALID_MASK:
                    break
            else:
                raise TimeoutError("Accelerator did not assert valid; check the overlay/IP name")

        raw = self.ip.read(REG_OUTPUT)
        return q4_12_to_float(raw & 0xFFFF)

    def compute_batch(self, x_values: Iterable[float]) -> List[float]:
        """Compute a sequence using the AXI4-Lite scalar command interface."""
        return [self.compute(x) for x in x_values]


if __name__ == "__main__":
    # This block only runs meaningfully ON the PYNQ board.
    acc = SigmoidAccelerator("/home/xilinx/jupyter_notebooks/overlay/design.bit")
    for x in [-4, -1, 0, 1, 4]:
        print(x, "->", acc.compute(x))
