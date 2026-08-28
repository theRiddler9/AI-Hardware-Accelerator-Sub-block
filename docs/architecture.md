# System Architecture

```
                 ┌─────────────────────────────────────────────┐
                 │              Zynq-7000 SoC (PYNQ-Z2)         │
                 │                                               │
  Jupyter  ───▶  │  PS (ARM Cortex-A9)                           │
  Notebook       │     │  AXI4-Lite                               │
  (Python)       │     ▼                                          │
                 │  ┌──────────────┐      ┌─────────────────┐    │
                 │  │ AXI4-Lite    │◀────▶│  Compute Core    │    │
                 │  │ Slave Wrapper│      │  (your algorithm  │    │
                 │  │ (slv_reg0-2) │      │   in Verilog)     │    │
                 │  └──────────────┘      └─────────────────┘    │
                 │            PL (FPGA fabric)                    │
                 └─────────────────────────────────────────────┘
```

## Data flow
1. Python (`accel_driver.py`) converts a float to fixed-point.
2. Writes it over AXI4-Lite to `slv_reg0` on the PS↔PL bridge.
3. The wrapper latches it into the compute core; core pipelines the result.
4. Python reads `slv_reg1`, converts fixed-point back to float.
5. Compared against the golden model (`model/float_model.py`) for validation.

## Design principles carried over from the reference sigmoid design
- **Fixed-point, not floating-point**, in hardware (Qm.n format) — division/exp/mult are expensive on FPGA fabric.
- **Powers-of-2 coefficients** wherever possible → multiplies become `>>`/`<<` shifts.
- **Pipeline, don't combinational-chain** — register between stages so Vivado can hit a high clock frequency (meet timing easily even on a hackathon deadline).
- **Validate top-down, build bottom-up**: agree on the register map and Qm.n format first; then model → RTL → integration, each checked against the previous stage's saved vectors.
