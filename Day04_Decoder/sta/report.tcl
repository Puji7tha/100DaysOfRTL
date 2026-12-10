read_liberty $::env(LIB)
read_verilog sim/$::env(TOP).v
link_design $::env(TOP)
read_sdc sta/decoder.sdc
report_checks -path_delay max -fields {slew cap}
