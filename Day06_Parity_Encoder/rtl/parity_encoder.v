`timescale 1ns/1ps
module parity_encoder (
    input  wire [3:0] data_in,
    output wire       even_parity,
    output wire       odd_parity
);

    assign even_parity = ^data_in;
    assign odd_parity = ~^data_in;

endmodule