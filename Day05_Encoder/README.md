# Day 5 — 8-to-3 One-Hot Encoder

Day 4 used a three-bit address to select one of eight outputs. Day 5 reverses
that operation for a one-hot input. For example, the decoder turns address
`101` into `00100000`. Given `req = 00100000`, this encoder returns
`code = 101` and `valid = 1`.

A controller with eight request lines can use the three-bit code to identify
which source is active. This design accepts exactly one active request.
An empty request or multiple simultaneous requests produce `valid = 0`
and `code = 000`.

| `req[7:0]` | Meaning | `code[2:0]` | `valid` |
|---|---|---|---:|
| `00000000` | No request | `000` | 0 |
| `00000001` | Request 0 only | `000` | 1 |
| `00100000` | Request 5 only | `101` | 1 |
| `00100001` | Requests 5 and 0 together | `000` | 0 |

The first two rows explain why `valid` is needed. When request 0 becomes
active, `code` stays at `000` while `valid` rises. The receiver uses `valid`
to decide when the index has meaning.

## Implementations

**Case-table encoder — `rtl/encoder.v`.** A `case` statement lists the eight
legal one-hot inputs. Each entry produces the corresponding index. The default
branch clears both outputs for every other binary input.

**Grouped encoder — `rtl/encoder_grouped.v`.** The input is split into
`req[3:0]` and `req[7:4]`. The full request is valid when one group contains
exactly one asserted bit and the other group is empty. Within each group, a
two-bit XOR identifies a pair containing exactly one `1`. The other pair must
be `00`. Three bit masks generate the index, and `valid` gates the final code.

The baseline missed the 1 ns timing budget on a path ending at `valid`.
The grouped implementation tested whether checking smaller groups could
reduce that delay. Gating the final index also meant a `code` bit could
become the slowest output.

## Verification

One self-checking Icarus Verilog testbench drove both implementations through
all 256 binary inputs. The scoreboard counted the asserted bits and recorded
their positions independently of either RTL implementation. It checked both
`valid` and `code`, including the required zero code for invalid requests.

Both implementations passed all 256 patterns: 8 valid one-hot requests,
1 empty request and 247 requests with multiple bits set.

During testbench development, the grouped check initially ran immediately
after `req` changed and sampled `x` on the first input. Moving both checks
after the same `#1` settling delay fixed the sampling issue. This delay belongs
to the testbench. The propagation delays below come from OpenSTA.

## Synthesis and timing

Both designs were synthesized with Yosys 0.52 and mapped with ABC using
`nangate45_slow.lib`. OpenSTA used the same constraints for both: a 1 ns
virtual-clock budget, zero external input and output delays, 50 ps input slew
and 5 fF output load.

| Measurement | Case-table encoder | Grouped encoder |
|---|---:|---:|
| Generic cells | 50 | 26 |
| Longest generic path | 7 gate levels | 6 gate levels |
| Mapped cell area | 27.930 µm² | 20.216 µm² |
| Worst mapped path | `req[7]` → `valid` | `req[3]` → `code[0]` |
| Worst input-to-output delay | 1.033 ns | 0.742 ns |
| Slack against 1 ns | −0.033 ns | +0.258 ns |

### What changed on the critical path

In the case-table encoder, the worst mapped path passed through four cells.
The first cell, a `NOR4_X1`, detects when requests 4–7 are all clear. Its
output drove four gate inputs. On the reported rising transition, that stage
contributed 0.606 ns, about 59% of the total 1.033 ns delay.

In the grouped encoder, the worst mapped path ended at `code[0]`. This is a
useful distinction between the two reports: Yosys identified a longest
generic path ending at `code[2]` by counting gate levels. OpenSTA identified
`code[0]` using the mapped cell delays and loads.

**Finding:** Grouping reduced mapped area by 27.6% and worst-path delay by
291 ps (28.2%). The case-table encoder missed the budget by 33 ps. The
grouped encoder met it with 258 ps of margin. These are pre-layout results
for this library corner and these constraints.

## Reproducing

Run the commands below from `Day05_Encoder/` in Bash.

### Simulate both implementations

```bash
mkdir -p sim
iverilog -Wall -g2012 -s tb_encoder -o sim/encoder_compare_tb \
  rtl/encoder.v rtl/encoder_grouped.v tb/tb_encoder.v &&
vvp sim/encoder_compare_tb
```

Expected summary:

```text
PASS: 256 patterns checked, 8 valid, 248 invalid
```

To inspect the transition from no request to request 0, open the waveform
and display `req`, `valid` and `code` around 1 ns:

```bash
gtkwave sim/encoder.vcd
```

### Compare generic gate count and depth

```bash
for top in encoder encoder_grouped; do
  yosys -l "sim/${top}-synth.log" \
    -p "read_verilog rtl/${top}.v; synth -top ${top}; check -assert; stat; ltp"
done
```

### Map both designs to Nangate45

Set `LIB` to the location of `nangate45_slow.lib`. The path below is the one
used in the local WSL run.

```bash
export LIB="$HOME/pdk/nangate45_slow.lib"

for top in encoder encoder_grouped; do
  yosys -l "sim/${top}-map.log" -p "
    read_verilog rtl/${top}.v
    synth -top ${top} -noabc
    abc -liberty ${LIB}
    clean
    stat -liberty ${LIB}
    write_verilog -noattr -noexpr sim/${top}-mapped.v
  "
done

grep -H 'Chip area' sim/encoder-map.log sim/encoder_grouped-map.log
```

### Run static timing analysis

Both scripts read `sta/encoder.sdc`. Run them in the same terminal so
OpenSTA can read the exported `LIB` path.

```bash
sta -exit sta/report.tcl | tee sim/encoder-sta.log
sta -exit sta/report_grouped.tcl | tee sim/encoder_grouped-sta.log

grep -HE 'Startpoint:|Endpoint:|data arrival time|slack \(' \
  sim/encoder-sta.log sim/encoder_grouped-sta.log
```