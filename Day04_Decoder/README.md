# Day 04 | 3-to-8 decoder

A register file can use three address bits to choose one of eight write destinations.
This block generates the select lines. The surrounding circuit supplies write enable.
For every stable binary address, exactly one active-high output must be asserted.

For example, address 101 selects destination 5, so only sel[5] goes high. The output is 00100000 in binary, or 20 in hexadecimal.

| addr | 000 | 001 | 010 | 011 | 100 | 101 | 110 | 111 |
|---|---|---|---|---|---|---|---|---|
| sel (hex) | 01 | 02 | 04 | 08 | 10 | 20 | 40 | 80 |

## Does a shift infer a barrel shifter here?

Try deriving output 5 first. It must be high only for 101, so its equation is
`addr[2] & ~addr[1] & addr[0]`. Each of the other seven outputs has a similar minterm.

- **Shift** moves a constant one to the addressed position. The explicit eight-bit
  width makes the intended result clear.
- **Compare** generates eight parallel equality tests. The loop runs at elaboration.

Prediction before synthesis — the constant operand should let the optimizer remove
general shifting logic. Both descriptions may share partial address terms. Compare
the final gate counts and longest paths to test that prediction. Equal counts alone
cannot establish identical wiring.

## Verification

A one-hot assertion alone would accept a decoder wired backwards. The scoreboard
clears an eight-bit word, sets the addressed bit and compares the entire result
against each DUT using case inequality. Unknown output bits fail for known inputs.
X/Z addresses are outside the contract and the two implementations may differ there.

The test covers addresses 0 and 7 explicitly, all 64 ordered pairs including repeats,
and 128 seeded random samples. That gives 258 checks per implementation.
Random ordering adds no new binary input values.

The 011 to 100 transition flips all three inputs. Unequal gate delays can briefly
select an unintended bank. Settled RTL samples cannot establish glitch freedom.
Use synchronous write enables with appropriate timing checks.

## Reproduce from this directory

```bash
bash run.sh
gtkwave sim/decoder.vcd
# Optional mapped area and pre-layout timing
LIB=/absolute/path/to/nangate45_slow.lib bash run.sh
```

The first command runs Icarus and Yosys. Inspect the final stat and ltp reports in
`sim/decoder.log` and `sim/decoder_compare.log`. Generic cell counts depend on the
tool version. Logic depth counts gates and carries no delay units.

The optional run uses ABC and OpenSTA. Check the library units before changing
libraries. The SDC assumes ns and fF, 50 ps input slew and 5 fF output load.
A virtual clock gives a 1 ns budget with zero external delays. Read the worst
input-to-output arrival and slack in the STA logs. This combinational block has no
intrinsic clock frequency. Routing and power are outside this experiment.

## Results

[Verified run](https://github.com/Puji7tha/100DaysOfRTL/actions/runs/48637812113) using Icarus and Yosys 0.33 (2584903a060).

| Implementation | Samples passed | Generic cells | Longest path (gates) |
|---|---:|---:|---:|
| Constant shift | 258/258 | 13 | 2 |
| Parallel comparison | 258/258 | 13 | 2 |

Both netlists contain eight ANDNOT, two ORNOT, one NAND, one NOT and one OR.
Neither retains a multiplexer cell. The constant one makes the shift a decode
operation, and spelling out the comparisons bought no reduction in count or
depth here. The shift is the shorter implementation to maintain.

### Local Nangate45 area and timing

Both implementations were mapped with Yosys 0.52 and ABC using `nangate45_slow.lib`.
OpenSTA measured the worst input-to-output delay against a 1 ns virtual-clock budget,
with 50 ps input slew and 5 fF output load.

| Measurement | Shift-based `decoder` | `decoder_compare` |
|---|---:|---:|
| Mapped cell area | 10.374 µm² | 10.374 µm² |
| Worst input-to-output path | `addr[0]` → `sel[1]` | `addr[2]` → `sel[4]` |
| Data arrival time | 0.34 ns | 0.36 ns |
| Slack against 1 ns budget | +0.66 ns | +0.64 ns |

Both implementations met the timing budget at the same mapped area. The shift-based
decoder had a 20 ps shorter worst-path delay in this pre-layout run.


Next up is the 8-to-3 encoder. Consider what its output should mean for zero or
multiple asserted inputs.

Topic sequence is inspired but the implementations and tests here were developed independently.
