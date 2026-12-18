module encoder_grouped (
    input  wire [7:0] req,
    output wire [2:0] code,
    output wire       valid
);
    wire [3:0] lo = req[3:0];
    wire [3:0] hi = req[7:4];

    // A group is empty when all four bits are zero.
    wire lo_empty = ~|lo;
    wire hi_empty = ~|hi;

    // Exactly one bit in a group:
    // one pair has exactly one bit set, and the other pair is empty.
    function one_in_four;
        input [3:0] group_bits;
        begin
            one_in_four =
                ((^group_bits[1:0]) & (~|group_bits[3:2])) |
                ((^group_bits[3:2]) & (~|group_bits[1:0]));
        end
    endfunction

    assign valid = (one_in_four(lo) & hi_empty) |
                   (one_in_four(hi) & lo_empty);

    // Each mask selects the request indices with that index bit set.
    wire [2:0] index_bits;
    assign index_bits[2] = |hi;                  // indices 4, 5, 6, 7
    assign index_bits[1] = |(req & 8'b11001100); // indices 2, 3, 6, 7
    assign index_bits[0] = |(req & 8'b10101010); // indices 1, 3, 5, 7

    assign code = valid ? index_bits : 3'b000;
endmodule