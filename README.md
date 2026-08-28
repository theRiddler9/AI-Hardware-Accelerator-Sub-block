# PYNQ-Z2 Hardware Accelerator — Hackathon Starter Kit

Reference design pattern: **Sigmoid PWL accelerator** (Q4.12 fixed point,
2-stage pipeline, AXI4-Lite, PYNQ Python driver). Swap the math/RTL for
whatever function your hackathon idea needs — the pipeline stays the same.

## Build order (do NOT skip steps or jump to Vivado first)

| # | Stage | Folder | Tool | Goal |
|---|-------|--------|------|------|
| 1 | Golden model | `model/float_model.py` | Python | Prove the algorithm is mathematically correct |
| 2 | Fixed-point model | `model/fixed_point_model.py` | Python | Prove the *hardware-shape* approximation (shifts/adds, Qm.n) is accurate enough |
| 3 | Generate test vectors | `model/generate_coeffs.py` | Python | Freeze input→output pairs so RTL has a ground truth to match, bit-exact |
| 4 | RTL core | `hardware/src/core/` | Verilog | Implement the exact same math as step 2, in hardware |
| 5 | RTL testbench | `hardware/sim/` | Vivado / iverilog | Simulate core against vectors from step 3 |
| 6 | AXI4-Lite wrapper | `hardware/src/axi_wrapper/` | Verilog + Vivado IP packager | Expose core via memory-mapped registers |
| 7 | Block design | Vivado GUI | Vivado | Zynq PS + AXI Interconnect + your IP → `.bit` / `.hwh` |
| 8 | PYNQ driver | `software/driver/accel_driver.py` | Python | Load overlay, read/write registers |
| 9 | Validation | `software/notebooks/02_validation.ipynb` | Jupyter | HW output vs. golden model, plot error |
| 10 | Demo/UI | `ui/dashboard.ipynb` | Jupyter + ipywidgets | Live interactive demo for judges |

**Why this order:** every later stage is validated against the previous
stage's saved output. If the RTL doesn't match, you know instantly whether
the bug is in the *math* (steps 1-3), the *hardware* (steps 4-6), or the
*integration* (steps 7-9) — instead of debugging blind inside Vivado.

## Quickstart

```bash
cd model
python3 float_model.py            # sanity check golden function
python3 fixed_point_model.py      # check quantization error is acceptable
python3 generate_coeffs.py        # writes data/test_vectors/vectors.csv + Verilog localparams
```

Then open `hardware/` in Vivado, package the IP, build the block design,
export `.bit`/`.hwh` into `overlay/`, and move to `software/notebooks/01_bringup.ipynb`.

See `docs/register_map.md` for the AXI register contract (agree on this
FIRST if you're splitting into a hardware team + software team).
