create_clock -name virtual_clk -period 1.0

set_input_delay 0.0 -clock virtual_clk [all_inputs]
set_output_delay 0.0 -clock virtual_clk [all_outputs]

set_input_transition 0.05 [all_inputs]
set_load 5.0 [all_outputs]