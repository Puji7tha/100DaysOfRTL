module encoder (
    input  wire [7:0] req,
    output reg  [2:0] code,
    output reg        valid
);

    //the combinational logic here.
always @* begin
    valid = 1'b1;

    case (req)
        8'b00000001: code = 3'd0;
        8'b00000010: code = 3'd1;
        8'b00000100: code = 3'd2;
        8'b00001000: code = 3'd3;
        8'b00010000: code = 3'd4;
        8'b00100000: code = 3'd5;
        8'b01000000: code = 3'd6;
        8'b10000000: code = 3'd7;
        default: begin
            code  = 3'd0;
            valid = 1'b0;
        end
    endcase
end

endmodule