`timescale 1ns/1ps
module tb_decoder;
    reg [2:0] addr;
    wire [7:0] shifted, compared;
    integer src, dst, n, seed, count;
    decoder dut(addr, shifted);
    decoder_compare alt(addr, compared);

    task check;
        input [2:0] a;
        reg [7:0] expected;
        begin
            addr = a;
            #1;
            // Construct the specified word independently by setting one bit.
            expected = 8'b0;
            expected[a] = 1'b1;
            if (shifted !== expected || compared !== expected)
                $fatal(1, "addr=%b expected=%b shift=%b compare=%b",
                       a, expected, shifted, compared);
            count = count + 1;
        end
    endtask

    initial begin
        if ($test$plusargs("waves")) begin
            $dumpfile("sim/decoder.vcd");
            $dumpvars(0, tb_decoder);
        end
        count = 0;
        seed = 42;
        check(0);
        check(7);
        for (src = 0; src < 8; src = src + 1)
            for (dst = 0; dst < 8; dst = dst + 1) begin
                check(src[2:0]);
                check(dst[2:0]);
            end
        for (n = 0; n < 128; n = n + 1)
            check($random(seed) & 7);
        $display("PASS %0d samples per implementation, all 64 ordered pairs", count);
        $finish;
    end
endmodule
