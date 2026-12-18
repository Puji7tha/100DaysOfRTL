set lib $::env(LIB)
yosys read_verilog rtl/parity_encoder.v
# Measure the generic ABC implementation before mapping it to Nangate45.
yosys synth -top parity_encoder
yosys check -assert
yosys stat
yosys ltp
yosys abc -liberty $lib
yosys clean
yosys stat -liberty $lib
yosys write_verilog -noattr sim/parity_encoder-mapped.v
