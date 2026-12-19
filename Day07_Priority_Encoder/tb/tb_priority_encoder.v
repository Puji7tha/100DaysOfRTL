`timescale 1ns/1ps

module tb_priority_encoder;

    reg  [7:0] req;

    wire [2:0] code;
    wire       valid;

    reg  [2:0] expected_code;
    reg        expected_valid;

    integer pattern;
    integer bit_index;
    integer valid_count;

    priority_encoder dut (
        .req   (req),
        .code  (code),
        .valid (valid)
    );

    initial begin
        $dumpfile("sim/priority_encoder.vcd");
        $dumpvars(0, tb_priority_encoder);

        valid_count = 0;

        for (pattern = 0; pattern < 256; pattern = pattern + 1) begin
            req = pattern[7:0];

            expected_code  = 3'd0;
            expected_valid = 1'b0;

            // Scan from lowest to highest priority.
            // The highest active index wins.
            for (bit_index = 0; bit_index < 8; bit_index = bit_index + 1) begin
                if (req[bit_index]) begin
                    expected_code  = bit_index[2:0];
                    expected_valid = 1'b1;
                end
            end

            #1;  // Allow combinational outputs to settle.

            if (code !== expected_code || valid !== expected_valid) begin
                $fatal(1,
                    "req=%b expected code=%b valid=%b, got code=%b valid=%b",
                    req, expected_code, expected_valid, code, valid);
            end

            if (valid) begin
                valid_count = valid_count + 1;
            end
        end

        $display("PASS: 256 patterns checked, %0d valid, %0d invalid",
                 valid_count, 256 - valid_count);

        $finish;
    end

endmodule