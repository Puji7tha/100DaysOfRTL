set top $::env(TOP)
set lib $::env(LIB)
yosys read_verilog rtl/decoder.v
yosys synth -top $top -noabc
yosys abc -liberty $lib
yosys clean
yosys stat -liberty $lib
yosys write_verilog -noattr -noexpr sim/$top.v
