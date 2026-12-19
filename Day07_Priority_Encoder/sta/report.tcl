read_liberty $::env(LIB)

read_verilog sim/priority_encoder-mapped.v

link_design priority_encoder

read_sdc sta/priority_encoder.sdc


check_setup

report_checks -path_delay max \
    -fields {slew cap input_pins} \
    -digits 3

report_worst_slack

report_tns