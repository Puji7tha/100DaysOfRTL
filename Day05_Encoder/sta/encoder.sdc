# Nangate45 units. Virtual clock supplies a 1 ns input-to-output budget.
create_clock -name budget -period 1.0
set_input_delay -clock budget 0 [all_inputs]
set_output_delay -clock budget 0 [all_outputs]
set_input_transition 0.05 [all_inputs]
set_load 5.0 [all_outputs]
