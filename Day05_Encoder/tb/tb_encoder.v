`timescale 1ns/1ps

module tb_encoder;
    reg  [7:0] req;

    wire [2:0] code;
    wire       valid;
    wire [2:0] grouped_code;
    wire       grouped_valid;

    reg  [2:0] expected_code;
    reg        expected_valid;

    integer pattern;
    integer bit_index;
    integer ones;
    integer valid_count;

    encoder dut (
        .req   (req),
        .code  (code),
        .valid (valid)
    );

    encoder_grouped grouped_dut (
        .req   (req),
        .code  (grouped_code),
        .valid (grouped_valid)
    );

    initial begin
        $dumpfile("sim/encoder.vcd");
        $dumpvars(0, tb_encoder);
        valid_count = 0;

        for (pattern = 0; pattern < 256; pattern = pattern + 1) begin
            req = pattern[7:0];

            // A valid input has exactly one set bit. Its position is the code.
            ones = 0;
            expected_code = 3'd0;

            for (bit_index = 0; bit_index < 8; bit_index = bit_index + 1) begin
                if (req[bit_index]) begin
                    ones = ones + 1;
                    expected_code = bit_index[2:0];
                end
            end

            expected_valid = (ones == 1);
            if (!expected_valid) begin
                expected_code = 3'd0;
            end

            #1;  // Allow both combinational outputs to settle.

            if (valid !== expected_valid || code !== expected_code) begin
                $fatal(1,
                    "baseline: req=%b expected valid=%b code=%b, got valid=%b code=%b",
                    req, expected_valid, expected_code, valid, code);
            end

            if (grouped_valid !== expected_valid ||
                grouped_code !== expected_code) begin
                $fatal(1,
                    "grouped: req=%b expected valid=%b code=%b, got valid=%b code=%b",
                    req, expected_valid, expected_code, grouped_valid, grouped_code);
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