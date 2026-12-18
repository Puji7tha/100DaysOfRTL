# Day 6 — 4-Bit Parity Encoder

A transmitter can append a parity bit to a four-bit word so that the receiver
can detect any odd number of bit flips. This encoder generates both choices
for the bit to append. The transmitter selects one according to the agreed
parity convention.

For example, `data_in = 0111` contains three ones. Appending `1` gives
`01111` with four ones (even parity). Appending `0` gives `01110` with
three ones (odd parity).

| `data_in[3:0]` | Ones in the input | `even_parity` | `odd_parity` |
|---|---:|---:|---:|
| `0000` | 0 | 0 | 1 |
| `0001` | 1 | 1 | 0 |
| `0011` | 2 | 0 | 1 |
| `0111` | 3 | 1 | 0 |
| `1111` | 4 | 0 | 1 |

Two bit flips preserve parity, so a receiver checking only parity would
miss that error.

## Implementation

In [rtl/parity_encoder.v](rtl/parity_encoder.v), reduction XOR (`^data_in`)
produces a `1` when the input contains an odd number of ones. Adding that
bit makes the total even. Reduction XNOR (`~^data_in`) produces the
complementary bit for odd parity. Both outputs are combinational.

## Verification

The [self-checking testbench](tb/tb_parity_encoder.v) counts the ones in
each input and uses the remainder after division by two to predict both
outputs independently of the RTL reduction operators. It waits 1 ns after
each input change and stops on the first mismatch.

Icarus Verilog 12.0 passed all 16 binary inputs. The first compile warned
that the RTL lacked a timescale. Matching the testbench's 1 ns time unit
and 1 ps precision cleared the warning. The simulation results and
synthesized gate counts stayed the same.

## Synthesis and timing

Yosys 0.52 reported **4 generic cells** and a longest path of **2 gate
levels**. ABC mapped the circuit to two `XOR2_X1` and two `XNOR2_X1` cells
with a combined area of **6.384 µm²** in `nangate45_slow.lib`.

The first level computes the XOR of `data_in[3:2]` and the XNOR of
`data_in[1:0]`. Both final gates use those same two intermediate signals.
Because the lower pair is already inverted, the final XNOR produces even
parity and the final XOR produces odd parity.

OpenSTA 2.0.17 used the same constraints as Day 5, with a 1 ns virtual
clock, zero external input and output delays, 50 ps input slew and 5 fF
load on each output.

| Measurement | `even_parity` | `odd_parity` |
|---|---:|---:|
| Worst-path startpoint | `data_in[3]` | `data_in[3]` |
| Shared first-stage XOR delay | 0.237 ns | 0.237 ns |
| Final gate | `XNOR2_X1` | `XOR2_X1` |
| Final gate delay | 0.188 ns | 0.266 ns |
| Worst input-to-output delay | 0.425 ns | 0.503 ns |
| Slack against 1 ns | +0.575 ns | +0.497 ns |

### Why the two paths differ

Both worst paths cross two gates and share the first XOR. The entire
**78 ps** difference comes from the final gate delays on the reported
transitions. The path to `odd_parity` sets the critical delay at 0.503 ns,
leaving 0.497 ns of margin. These pre-layout estimates exclude extracted
routing parasitics. The virtual clock sets an input-to-output budget for
this combinational block, so there is no registered Fmax to report.

## Reproducing

Run the commands below from `Day06_Parity_Encoder/` in Bash. The script
defaults to `$HOME/pdk/nangate45_slow.lib`. Set `LIB` to the full path if
the library is installed elsewhere.

### Simulate all 16 inputs

```bash
./run.sh sim
```

The expected summary is `PASS: 16 patterns checked`. To inspect the
worked example, display `data_in`, `even_parity` and `odd_parity` between
7 and 8 ns in GTKWave.

```bash
gtkwave sim/parity_encoder.vcd
```

### Synthesize and map to Nangate45

```bash
./run.sh synth
grep -E 'Number of cells|Longest topological path|Chip area' sim/parity_encoder-synth.log
```

### Run static timing analysis

OpenSTA reads `sim/parity_encoder-mapped.v` from the synthesis step and
applies [sta/parity_encoder.sdc](sta/parity_encoder.sdc).

```bash
./run.sh sta
grep -E 'Startpoint:|Endpoint:|data arrival time|slack' sim/parity_encoder-sta.log
```

To run all three stages in order, use `./run.sh all`. The logs, waveform
and mapped netlist stay under the Git-ignored `sim/` directory.
