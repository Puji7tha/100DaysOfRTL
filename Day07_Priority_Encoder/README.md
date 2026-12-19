# Day 7 — 8-to-3 Priority Encoder

An 8-to-3 priority encoder converts eight request lines into the
three-bit binary index of the highest-priority active request.

Day 5's one-hot encoder accepted exactly one active request. This
design resolves simultaneous requests by assigning the highest
priority to `req[7]` and the lowest priority to `req[0]`.

For example, when `req = 01011010`, requests 6, 4, 3 and 1 are
active. Request 6 wins, producing `code = 110` and `valid = 1`.

Priority encoders are used in interrupt controllers, arbitration
logic and resource allocation circuits.

## Interface

| Signal | Direction | Width | Description |
|---|---|---:|---|
| `req` | Input | 8 | Request lines |
| `code` | Output | 3 | Highest-priority active index |
| `valid` | Output | 1 | At least one request is active |

## Truth table

| `req[7:0]` | `code[2:0]` | `valid` |
|---|---|---:|
| `1xxxxxxx` | `111` | 1 |
| `01xxxxxx` | `110` | 1 |
| `001xxxxx` | `101` | 1 |
| `0001xxxx` | `100` | 1 |
| `00001xxx` | `011` | 1 |
| `000001xx` | `010` | 1 |
| `0000001x` | `001` | 1 |
| `00000001` | `000` | 1 |
| `00000000` | `000` | 0 |

Here, `x` represents a don't-care input. Lower-priority requests
cannot change the result once a higher-priority request is active.

The `valid` signal distinguishes request 0 from an empty request.
Both produce `code = 000`.

## Implementation

The RTL in `rtl/priority_encoder.v` uses a combinational `if-else`
ladder to establish MSB-first priority.

A default assignment sets `code` to zero, covering both an empty
request and request 0. Assigning the output on every execution path
prevents unintended latch inference.

A reduction OR generates `valid` independently of the priority
encoding logic.

## Verification

A self-checking Icarus Verilog testbench exercised all 256 binary
input combinations.

The independent reference model scanned the request vector from
index 0 to index 7, updating the expected code whenever it encountered
an asserted bit. The final recorded index was the highest active
request.

The RTL evaluated priority from the highest index downward.
The reference model evaluated requests in the opposite direction.

| Input category | Patterns | Passed |
|---|---:|---:|
| Empty request | 1 | 1 |
| Single active request | 8 | 8 |
| Multiple active requests | 247 | 247 |
| Total | 256 | 256 |

Simulation result:

```text
PASS: 256 patterns checked, 255 valid, 1 invalid
```

GTKWave inspection showed the encoded output changing at priority
boundaries. For example, requests `00000010` and `00000011` both
produced `001` because request 1 takes priority over request 0.

## Synthesis and timing

The design was synthesized using Yosys 0.52 and mapped with ABC
using the Nangate45 slow-corner Liberty library.

OpenSTA performed pre-layout static timing analysis using a virtual
clock with a 1 ns timing budget.

| Timing assumption | Value |
|---|---:|
| Virtual clock period | 1 ns |
| Input delay | 0 ns |
| Output delay | 0 ns |
| Input transition | 50 ps |
| Output load | 5 fF |

### Results

| Measurement | Result |
|---|---:|
| Generic cells | 20 |
| Longest generic path | 6 gate levels |
| Mapped cell area | 12.768 µm² |
| Worst mapped path | `req[7]` → `valid` |
| Worst input-to-output delay | 0.751 ns |
| Slack against 1 ns | +0.249 ns |
| Timing status | MET |

### How synthesis simplified the priority logic

The RTL describes priority using an `if-else` ladder. The synthesized
generic netlist implements the output bits using Boolean gate networks.

The most significant output bit simplifies to:

```verilog
assign code[2] = |req[7:4];
```

Any active request in the upper four positions guarantees that the
winning index is between 4 and 7. All four indices have a most
significant bit of 1.

The lower output bits require additional logic to account for
higher-priority requests.

### Critical path

Yosys reported a six-level generic path from `req[2]` to `code[0]`,
consisting of three ANDNOT gates alternating with three OR gates.

After technology mapping, OpenSTA 2.0.17 identified the worst
timing path from `req[7]` to `valid`.

| Cell | Incremental delay | Contribution |
|---|---:|---:|
| OR4_X1 | 0.531 ns | 70.7% |
| OR2_X1 | 0.219 ns | 29.2% |

The four-input OR gate contributed approximately 71% of the
total critical-path delay. The reported arrival time was 0.751 ns,
including rounding of individual cell delays.

Although the longest generic path contained six gate levels,
the timing-critical mapped path contained only two cells.
This demonstrates how cell characteristics, input transition
and capacitive loading influence propagation delay.

**Finding:** The priority encoder met the 1 ns timing budget
with 249 ps of positive slack and zero total negative slack.

These are pre-layout results for the Nangate45 slow corner.

## Reproducing

Run the following commands from `Day07_Priority_Encoder/` in Bash.

### Simulation

```bash
mkdir -p sim

iverilog -Wall -g2012 -s tb_priority_encoder \
  -o sim/priority_encoder_tb \
  rtl/priority_encoder.v tb/tb_priority_encoder.v &&
vvp sim/priority_encoder_tb
```

### Waveform inspection

```bash
gtkwave sim/priority_encoder.vcd
```

Display `req`, `code`, `valid`, `expected_code` and `expected_valid`.

### Generic synthesis

```bash
yosys -l sim/priority_encoder-synth.log -p '
    read_verilog rtl/priority_encoder.v
    synth -top priority_encoder
    check -assert
    stat
    ltp
    write_verilog -noattr sim/priority_encoder_generic.v
'
```

### Technology mapping

```bash
export LIB="$HOME/pdk/nangate45_slow.lib"

yosys -l sim/priority_encoder-map.log -p "
    read_verilog rtl/priority_encoder.v
    synth -top priority_encoder -noabc
    abc -liberty ${LIB}
    clean
    check
    stat -liberty ${LIB}
    write_verilog -noattr -noexpr sim/priority_encoder-mapped.v
"

grep "Chip area" sim/priority_encoder-map.log
```

### Static timing analysis

Run OpenSTA in the same terminal with the exported library path.

```bash
sta -exit sta/report.tcl | tee sim/priority_encoder-sta.log

grep -E "Startpoint:|Endpoint:|data arrival time|slack \(" \
  sim/priority_encoder-sta.log
```