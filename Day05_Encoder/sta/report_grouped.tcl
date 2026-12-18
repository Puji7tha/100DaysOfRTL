read_liberty $::env(LIB)
read_verilog sim/encoder_grouped-mapped.v
link_design encoder_grouped
read_sdc sta/encoder.sdc
report_checks -path_delay max -fields {slew cap} -digits 3