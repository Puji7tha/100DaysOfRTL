read_liberty $::env(LIB)
read_verilog sim/parity_encoder-mapped.v
link_design parity_encoder
read_sdc sta/parity_encoder.sdc
check_setup -verbose
foreach pin {even_parity odd_parity} {
 report_checks -to [get_ports $pin] -path_delay max -fields {slew cap} -digits 3
}
