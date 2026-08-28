# Paste this into your coding agent — Phase 2: Debug & Link (RTL → Vivado → PYNQ)

Context: I have RTL for a compute core in `hardware/src/core/`, an
AXI4-Lite wrapper in `hardware/src/axi_wrapper/axi_lite_wrapper.v`, and a
Python golden/fixed-point model in `model/`. I need to get from
"simulated RTL" to "running bitstream on a PYNQ-Z2 with a working Python
driver." Help me work through the following checklist, telling me exactly
what to check or run at each step, and ask me to paste back terminal
output / error messages / screenshots so you can diagnose failures.

## A. RTL simulation sign-off (before touching Vivado)
1. Confirm `hardware/sim/tb_*.v` passes 100% against `data/test_vectors/vectors.csv`.
   If there are mismatches, help me determine whether it's:
   - a pipeline-latency counting bug in the testbench,
   - a rounding/truncation difference vs. the Python model, or
   - a genuine RTL logic bug (wrong shift amount, wrong constant, sign handling).
2. Once it passes, tell me how to also run it inside Vivado's XSim as a
   sanity check that the syntax is Vivado-clean (iverilog is sometimes
   more permissive than Vivado's synthesizer).

## B. Packaging as a Vivado IP
3. Walk me through Tools > Create and Package New IP > "Package a
   specification for a new peripheral" (AXI4-Lite), reusing the register
   map in `docs/register_map.md`. Tell me exactly which fields of the
   wizard to fill in (number of registers, bus interface name, etc.)
   so the generated template lines up with the register offsets I
   already defined, and how to swap in my hand-written
   `axi_lite_wrapper.v` + core RTL as the packaged IP's source instead of
   the wizard's boilerplate.
4. Common packaging errors to watch for — help me interpret Vivado error
   messages if I hit: port width mismatches between the AXI wrapper and
   Zynq's AXI Interconnect, missing `ip_repo` path in Project Settings,
   or "IP definition contains errors" during re-package.

## C. Block design and constraints
5. Guide me through adding the Zynq7 Processing System IP, running "Run
   Block Automation," connecting my custom IP via an AXI Interconnect
   (or directly if using the PS's M_AXI_GP0 port), and running "Run
   Connection Automation."
6. Check my `hardware/constraints/pynqz2.xdc` — help me verify I only
   need it if I'm using PL pins directly (e.g. Arduino/Pi header GPIO,
   XADC). If everything is AXI-only (PS↔PL over the internal bus), tell
   me I can skip board-pin constraints entirely.
7. Help me interpret synthesis/implementation errors — especially timing
   failures (WNS negative). Common hackathon fixes: add another pipeline
   stage, reduce clock frequency in the Zynq PS config, or simplify
   critical-path logic.

## D. Bitstream export and board bring-up
8. Confirm the exact File > Export > Export Hardware steps (include
   bitstream) and that both `.bit` and `.hwh` filenames match (same
   basename) before I copy them into `overlay/`.
9. Help me write/verify `scripts/flash_and_run.sh` to `scp` `overlay/*.bit`,
   `overlay/*.hwh`, and `software/notebooks/01_bringup.ipynb` onto the
   PYNQ board at `xilinx@pynq:/home/xilinx/jupyter_notebooks/`.
10. In `software/notebooks/01_bringup.ipynb`, help me debug the first
    `Overlay(...)` load and first raw register read/write — common
    failures are: wrong IP name in `overlay.ip_dict` (help me `print()`
    it to find the actual instance name), address offset off-by-4
    (word vs. byte addressing), or overlay load hanging (usually a
    `.hwh`/`.bit` filename mismatch or wrong overlay path).
11. Once raw reads/writes work, help me debug `accel_driver.py`
    end-to-end against `model/fixed_point_model.py` — if outputs don't
    match, walk through: is the Python-side Q4.12 conversion consistent
    with what actually got synthesized, is `valid`/`start` handshaking
    timing correct, is there a sign-extension bug reading back negative
    values from a 32-bit AXI register into a 16-bit signed field.

For every error I paste you, first tell me which of A/B/C/D layer it's
in (model, RTL/sim, Vivado/synthesis, or PYNQ/software) before proposing
a fix — that tells us who "owns" the bug if we're a multi-person team.
