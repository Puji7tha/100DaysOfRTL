`timescale 1ns/1ps

module tb_parity_encoder;

    reg  [3:0] data_in;

    wire even_parity;
    wire odd_parity;

    reg expected_even;
    reg expected_odd;

    integer pattern;
    integer bit_index;
    integer ones;

    parity_encoder dut (
        .data_in     (data_in),
        .even_parity (even_parity),
        .odd_parity  (odd_parity)
    );

    initial begin
        $dumpfile("sim/parity_encoder.vcd");
        $dumpvars(0, tb_parity_encoder);

        for (pattern = 0; pattern < 16; pattern = pattern + 1) begin
            data_in = pattern[3:0];

            // Count the number of asserted input bits.
            ones = 0;

            for (bit_index = 0; bit_index < 4; bit_index = bit_index + 1) begin
                if (data_in[bit_index])
                    ones = ones + 1;
            end

            // Calculate expected parity independently.
            expected_even = (ones % 2 == 1);
            expected_odd  = (ones % 2 == 0);

            #1;  // Allow combinational outputs to settle.

            if (even_parity !== expected_even ||
                odd_parity !== expected_odd) begin

                $fatal(1,
                    "data_in=%b expected even=%b odd=%b, got even=%b odd=%b",
                    data_in, expected_even, expected_odd,
                    even_parity, odd_parity);
            end
        end

        $display("PASS: 16 patterns checked");

        $finish;
    end

endmodule