# Paste this into your coding agent (Claude Code / Cursor / etc.) — Phase 1: Build

I'm building an FPGA hardware accelerator for a hackathon, targeting a
PYNQ-Z2 board (Zynq-7000 SoC), using Vivado for RTL/synthesis and PYNQ
(Jupyter/Python) for the software side. I already have a starter project
structure with these folders: docs/, model/, hardware/src/core,
hardware/src/axi_wrapper, hardware/sim, hardware/constraints, overlay/,
software/driver, software/utils, software/notebooks, ui/, data/test_vectors,
scripts/.

My accelerator computes: <DESCRIBE YOUR ALGORITHM HERE — e.g. "an 8-tap
FIR filter", "a 3x3 edge-detection convolution", "a custom hash function">.

Please do the following, in order, and pause for me to confirm at each
numbered step before moving to the next:

1. Open `model/float_model.py` and replace `golden_function` with a correct
   floating-point implementation of my algorithm above. Add a `__main__`
   block that prints a handful of test cases.

2. Open `model/fixed_point_model.py`. Design a hardware-friendly fixed-point
   version of the same algorithm:
   - Prefer powers-of-2 coefficients so multiplies become bit shifts.
   - Use the Q4.12 format already defined (`float_to_fixed`/`fixed_to_float`)
     unless my data range needs a different Qm.n split — if so, tell me why
     and update `docs/register_map.md` to match.
   - Compute and print the max absolute error vs. the float model over a
     representative input sweep. Flag it clearly if error looks too high
     for a believable demo.

3. Update `model/generate_coeffs.py` if the vector generation range or
   format needs to change for my algorithm, then run it and show me the
   first 10 lines of `data/test_vectors/vectors.csv`.

4. Write the RTL in `hardware/src/core/` implementing EXACTLY the same
   math as step 2's fixed-point model (same thresholds/shifts/constants).
   Use a pipelined design (register between stages, like the existing
   `sigmoid_pwl.v` example) so Vivado can hit a comfortable clock frequency.
   Name the top module clearly and match its port names to what
   `hardware/src/axi_wrapper/axi_lite_wrapper.v` expects
   (`din_q4_12`, `valid_in`, `dout_q4_12`, `valid_out`, `clk`, `rst_n`) —
   or tell me what you changed and update the wrapper instantiation too.

5. Update `hardware/sim/tb_sigmoid_pwl.v` (rename if useful) to instantiate
   my new core, and tell me the exact `iverilog`/`vvp` (or Vivado xsim)
   commands to run the simulation against `data/test_vectors/vectors.csv`.

6. Update `docs/register_map.md` and `hardware/src/axi_wrapper/axi_lite_wrapper.v`
   if my register needs differ from the 3-register (input/output/status)
   pattern already there — e.g. if I need multiple inputs (like FIR taps)
   or a streaming AXI-Stream interface instead of AXI4-Lite (better for
   continuous data like image/audio streams — tell me if you think I need
   this based on my algorithm description above).

7. Update `software/driver/accel_driver.py` and `software/utils/fixed_point.py`
   to match any changes to the register map or fixed-point format.

Show me a summary at the end of exactly what changed in each file and
what commands I need to run next (simulation, then Vivado steps).
