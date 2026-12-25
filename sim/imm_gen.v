// imm_gen.v — builds the sign-extended immediate for each format (ISA_Spec section 3).

`timescale 1ns/1ps

module imm_gen (
    input  wire [31:0] instr,
    input  wire [2:0]  imm_type,
    output reg  [31:0] imm
);

    localparam I = 3'd0, S = 3'd1, B = 3'd2, U = 3'd3, J = 3'd4;

    always @(*) begin
        case (imm_type)
            I:       imm = {{20{instr[31]}}, instr[31:20]};
            S:       imm = {{20{instr[31]}}, instr[31:25], instr[11:7]};
            B:       imm = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0};
            U:       imm = {instr[31:12], 12'b0};
            J:       imm = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0};
            default: imm = 32'b0;
        endcase
    end

endmodule
