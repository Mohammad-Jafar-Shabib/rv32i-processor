// control.v — main decoder. Maps every instruction in ISA_Spec section 4 to the
// datapath control signals and the ALU control word of section 7.

`timescale 1ns/1ps

module control (
    input  wire [31:0] instr,
    output reg         reg_write,
    output reg         alu_src_a,   // 0: rs1, 1: PC
    output reg         alu_src_b,   // 0: rs2, 1: immediate
    output reg  [3:0]  alu_ctrl,
    output reg  [2:0]  imm_type,    // I=0 S=1 B=2 U=3 J=4
    output reg         mem_read,
    output reg         mem_write,
    output reg  [1:0]  wb_sel,      // 0: ALU, 1: data RAM, 2: PC+4
    output reg         branch,
    output reg         jal,
    output reg         jalr,
    output reg         ecall,
    output reg         ebreak,
    output reg         illegal
);

    localparam OP     = 7'b0110011, OP_IMM = 7'b0010011, LOAD  = 7'b0000011,
               STORE  = 7'b0100011, BRANCH = 7'b1100011, LUI   = 7'b0110111,
               AUIPC  = 7'b0010111, JAL    = 7'b1101111, JALR  = 7'b1100111,
               FENCE  = 7'b0001111, SYSTEM = 7'b1110011;

    localparam ADD  = 4'b0000, SUB  = 4'b0001, SLL = 4'b0010, SLT = 4'b0011,
               SLTU = 4'b0100, XOR_ = 4'b0101, SRL = 4'b0110, SRA = 4'b0111,
               OR_  = 4'b1000, AND_ = 4'b1001, PASSB = 4'b1111;

    localparam I = 3'd0, S = 3'd1, B = 3'd2, U = 3'd3, J = 3'd4;

    wire [6:0] opcode = instr[6:0];
    wire [2:0] funct3 = instr[14:12];
    wire [6:0] funct7 = instr[31:25];
    wire       f7_std = (funct7 == 7'b0000000);
    wire       f7_alt = (funct7 == 7'b0100000);

    // ALU operation shared by OP and OP-IMM.
    reg [3:0] arith_op;
    always @(*) begin
        case (funct3)
            3'b000: arith_op = (opcode == OP && f7_alt) ? SUB : ADD;
            3'b001: arith_op = SLL;
            3'b010: arith_op = SLT;
            3'b011: arith_op = SLTU;
            3'b100: arith_op = XOR_;
            3'b101: arith_op = f7_alt ? SRA : SRL;
            3'b110: arith_op = OR_;
            default: arith_op = AND_;
        endcase
    end

    always @(*) begin
        reg_write = 1'b0;  alu_src_a = 1'b0;  alu_src_b = 1'b0;  alu_ctrl = ADD;
        imm_type  = I;     mem_read  = 1'b0;  mem_write = 1'b0;  wb_sel   = 2'd0;
        branch    = 1'b0;  jal       = 1'b0;  jalr      = 1'b0;
        ecall     = 1'b0;  ebreak    = 1'b0;  illegal   = 1'b0;

        case (opcode)
            OP: begin
                reg_write = 1'b1;
                alu_ctrl  = arith_op;
                illegal   = !(f7_std || (f7_alt && (funct3 == 3'b000 || funct3 == 3'b101)));
            end
            OP_IMM: begin
                reg_write = 1'b1;
                alu_src_b = 1'b1;
                alu_ctrl  = arith_op;
                illegal   = (funct3 == 3'b001 && !f7_std) ||
                            (funct3 == 3'b101 && !(f7_std || f7_alt));
            end
            LOAD: begin
                reg_write = 1'b1;
                alu_src_b = 1'b1;
                mem_read  = 1'b1;
                wb_sel    = 2'd1;
                illegal   = (funct3 == 3'b011 || funct3 == 3'b110 || funct3 == 3'b111);
            end
            STORE: begin
                alu_src_b = 1'b1;
                imm_type  = S;
                mem_write = 1'b1;
                illegal   = (funct3 > 3'b010);
            end
            BRANCH: begin
                imm_type = B;
                branch   = 1'b1;
                illegal  = (funct3 == 3'b010 || funct3 == 3'b011);
                case (funct3[2:1])
                    2'b10:   alu_ctrl = SLT;    // BLT, BGE
                    2'b11:   alu_ctrl = SLTU;   // BLTU, BGEU
                    default: alu_ctrl = SUB;    // BEQ, BNE
                endcase
            end
            LUI: begin
                reg_write = 1'b1;
                alu_src_b = 1'b1;
                imm_type  = U;
                alu_ctrl  = PASSB;
            end
            AUIPC: begin
                reg_write = 1'b1;
                alu_src_a = 1'b1;
                alu_src_b = 1'b1;
                imm_type  = U;
            end
            JAL: begin
                reg_write = 1'b1;
                imm_type  = J;
                wb_sel    = 2'd2;
                jal       = 1'b1;
            end
            JALR: begin
                reg_write = 1'b1;
                alu_src_b = 1'b1;
                wb_sel    = 2'd2;
                jalr      = 1'b1;
                illegal   = (funct3 != 3'b000);
            end
            FENCE: illegal = (funct3 != 3'b000);   // no-op in this design
            SYSTEM: begin
                ecall   = (instr == 32'h0000_0073);
                ebreak  = (instr == 32'h0010_0073);
                illegal = !(ecall || ebreak);
            end
            default: illegal = 1'b1;
        endcase
    end

endmodule
