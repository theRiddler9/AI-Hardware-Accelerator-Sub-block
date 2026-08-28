# AXI4-Lite Register Map (freeze this before splitting into HW/SW tracks)

Base address is whatever Vivado assigns your IP in the address editor
(check `overlay/design.hwh` or the Vivado Address Editor tab).

| Offset | Name       | Width | Direction | Description                                   |
|--------|------------|-------|-----------|------------------------------------------------|
| 0x00   | slv_reg0   | 32b   | PS → PL (write) | bits [15:0] = input data (Q4.12). Write bit [16] as `1` to issue one `start` command; hardware converts it to a one-clock pulse. |
| 0x04   | slv_reg1   | 32b   | PL → PS (read)  | bits [15:0] = output data (Q4.12 fixed point) |
| 0x08   | slv_reg2   | 32b   | PL → PS (read)  | bit [0] = `valid` (result ready). bit [1] = `busy` |

## Handshake protocol

1. SW writes input value to `slv_reg0` (with `start`=1).
2. HW latches the input, converts `start` into one core-clock pulse, and begins pipelined computation. `busy` is asserted until the result is ready.
3. SW polls `slv_reg2` bit 0 (`valid`) — or just waits `N` clock-equivalent
   time since latency is fixed/pipelined (2-3 cycles @ 100MHz is sub-microsecond,
   so for a single-shot low-throughput demo you can usually skip polling
   entirely and just read `slv_reg1` immediately after write).
4. SW reads result from `slv_reg1`. Each new start command clears any previous `valid` status.

AXI4-Lite is appropriate here because one scalar input produces one scalar
output. Use AXI-Stream only if the demo later needs sustained sample streams
(for example, an image or audio pipeline).

## Fixed-point format

- Format: **Q4.12** (1 sign bit + 3 integer bits + 12 fractional bits), 16-bit signed.
- `1.0` → `0x1000` (4096 decimal)
- `0.5` → `0x0800` (2048 decimal)
- `float_to_fixed(x) = round(x * 2**12) & 0xFFFF`
- `fixed_to_float(x) = (x - 65536 if x >= 32768 else x) / 2**12`

Change this table first if your project's data range needs more integer
bits or more precision — keep `model/`, `hardware/`, and `software/` in sync.
