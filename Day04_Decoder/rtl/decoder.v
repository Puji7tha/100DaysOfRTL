`timescale 1ns/1ps
module decoder(input wire [2:0] addr, output wire [7:0] sel);
    assign sel = 8'b00000001 << addr;
endmodule

module decoder_compare(input wire [2:0] addr, output wire [7:0] sel);
    genvar i;
    generate
        for (i = 0; i < 8; i = i + 1) begin : decode
            localparam [2:0] INDEX = i;
            assign sel[i] = (addr == INDEX);
        end
    endgenerate
endmodule
