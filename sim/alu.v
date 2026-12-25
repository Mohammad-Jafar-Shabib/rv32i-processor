// alu.v — 32-bit ALU. Control encoding follows ISA_Spec section 7.
// SLT and SLTU are derived from the subtract path, so no extra comparator is used.

`timescale 1ns/1ps

module alu (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [3:0]  ctrl,
    output reg  [31:0] result,
    output wire        zero,      // result == 0 (A == B after SUB)
    output wire        sign,      // result[31]
    output wire        overflow   // signed overflow, valid for ADD and SUB only
);

    localparam ADD  = 4'b0000, SUB  = 4'b0001, SLL = 4'b0010, SLT = 4'b0011,
               SLTU = 4'b0100, XOR_ = 4'b0101, SRL = 4'b0110, SRA = 4'b0111,
               OR_  = 4'b1000, AND_ = 4'b1001, PASSB = 4'b1111;

    // One adder: A + B, or A + ~B + 1 for SUB / SLT / SLTU.
    wire        subtract = (ctrl == SUB) || (ctrl == SLT) || (ctrl == SLTU);
    wire [31:0] b_in     = subtract ? ~b : b;
    wire [32:0] sum      = {1'b0, a} + {1'b0, b_in} + {32'b0, subtract};
    wire        ovf      = (a[31] == b_in[31]) && (sum[31] != a[31]);

    always @(*) begin
        case (ctrl)
            ADD, SUB: result = sum[31:0];
            SLL:      result = a << b[4:0];
            SLT:      result = {31'b0, sum[31] ^ ovf};
            SLTU:     result = {31'b0, ~sum[32]};      // no carry-out = borrow
            XOR_:     result = a ^ b;
            SRL:      result = a >> b[4:0];
            SRA:      result = $signed(a) >>> b[4:0];
            OR_:      result = a | b;
            AND_:     result = a & b;
            PASSB:    result = b;
            default:  result = 32'b0;
        endcase
    end

    assign zero     = (result == 32'b0);
    assign sign     = result[31];
    assign overflow = ((ctrl == ADD) || (ctrl == SUB)) && ovf;

endmodule
