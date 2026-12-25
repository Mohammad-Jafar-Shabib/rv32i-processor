// tb_control.v — checks the control signals of all 40 instructions in ISA_Spec
// section 4, illegal encodings, and the immediate of every format.

`timescale 1ns/1ps

module tb_control;

    reg  [31:0] instr;
    wire        reg_write, alu_src_a, alu_src_b, mem_read, mem_write;
    wire        branch, jal, jalr, ecall, ebreak, illegal;
    wire [3:0]  alu_ctrl;
    wire [2:0]  imm_type;
    wire [1:0]  wb_sel;
    wire [31:0] imm;

    control dut (
        .instr(instr), .reg_write(reg_write), .alu_src_a(alu_src_a),
        .alu_src_b(alu_src_b), .alu_ctrl(alu_ctrl), .imm_type(imm_type),
        .mem_read(mem_read), .mem_write(mem_write), .wb_sel(wb_sel),
        .branch(branch), .jal(jal), .jalr(jalr),
        .ecall(ecall), .ebreak(ebreak), .illegal(illegal)
    );
    imm_gen u_imm (.instr(instr), .imm_type(imm_type), .imm(imm));

    integer errors = 0, checks = 0;

    // {reg_write, src_a, src_b, alu_ctrl, mem_read, mem_write, wb_sel, branch, jal, jalr}
    wire [13:0] got = {reg_write, alu_src_a, alu_src_b, alu_ctrl, mem_read, mem_write,
                       wb_sel, branch, jal, jalr};

    task check(input [8*8-1:0] name, input [31:0] code, input [13:0] want);
        begin
            instr = code; #1 checks = checks + 1;
            if (got !== want || illegal !== 1'b0) begin
                errors = errors + 1;
                $display("FAIL %0s: got %b, expected %b, illegal=%b", name, got, want, illegal);
            end
        end
    endtask

    task check_illegal(input [31:0] code);
        begin
            instr = code; #1 checks = checks + 1;
            if (illegal !== 1'b1) begin
                errors = errors + 1;
                $display("FAIL %h should be illegal", code);
            end
        end
    endtask

    task check_imm(input [31:0] code, input [31:0] want);
        begin
            instr = code; #1 checks = checks + 1;
            if (imm !== want) begin
                errors = errors + 1;
                $display("FAIL imm of %h: got %h, expected %h", code, imm, want);
            end
        end
    endtask

    // Encodings use rd=x5, rs1=x6, rs2=x7. R(f7,f3), IA(f7,f3), L/ST/BR(f3).
    function [31:0] R (input [6:0] f7, input [2:0] f3); R  = {f7, 5'd7, 5'd6, f3, 5'd5, 7'b0110011}; endfunction
    function [31:0] IA(input [6:0] f7, input [2:0] f3); IA = {f7, 5'd7, 5'd6, f3, 5'd5, 7'b0010011}; endfunction
    function [31:0] L (input [2:0] f3); L  = {12'd8, 5'd6, f3, 5'd5, 7'b0000011}; endfunction
    function [31:0] ST(input [2:0] f3); ST = {7'd0, 5'd7, 5'd6, f3, 5'd8, 7'b0100011}; endfunction
    function [31:0] BR(input [2:0] f3); BR = {7'd0, 5'd7, 5'd6, f3, 5'd8, 7'b1100011}; endfunction

    initial begin
        //                                          rw a b alu  mr mw wb br j jr
        check("ADD",    R(7'h00, 3'd0),         14'b1_0_0_0000_0_0_00_0_0_0);
        check("SUB",    R(7'h20, 3'd0),         14'b1_0_0_0001_0_0_00_0_0_0);
        check("SLL",    R(7'h00, 3'd1),         14'b1_0_0_0010_0_0_00_0_0_0);
        check("SLT",    R(7'h00, 3'd2),         14'b1_0_0_0011_0_0_00_0_0_0);
        check("SLTU",   R(7'h00, 3'd3),         14'b1_0_0_0100_0_0_00_0_0_0);
        check("XOR",    R(7'h00, 3'd4),         14'b1_0_0_0101_0_0_00_0_0_0);
        check("SRL",    R(7'h00, 3'd5),         14'b1_0_0_0110_0_0_00_0_0_0);
        check("SRA",    R(7'h20, 3'd5),         14'b1_0_0_0111_0_0_00_0_0_0);
        check("OR",     R(7'h00, 3'd6),         14'b1_0_0_1000_0_0_00_0_0_0);
        check("AND",    R(7'h00, 3'd7),         14'b1_0_0_1001_0_0_00_0_0_0);
        check("ADDI",   IA(7'h20, 3'd0),        14'b1_0_1_0000_0_0_00_0_0_0);
        check("SLTI",   IA(7'h00, 3'd2),        14'b1_0_1_0011_0_0_00_0_0_0);
        check("SLTIU",  IA(7'h00, 3'd3),        14'b1_0_1_0100_0_0_00_0_0_0);
        check("XORI",   IA(7'h7F, 3'd4),        14'b1_0_1_0101_0_0_00_0_0_0);
        check("ORI",    IA(7'h7F, 3'd6),        14'b1_0_1_1000_0_0_00_0_0_0);
        check("ANDI",   IA(7'h7F, 3'd7),        14'b1_0_1_1001_0_0_00_0_0_0);
        check("SLLI",   IA(7'h00, 3'd1),        14'b1_0_1_0010_0_0_00_0_0_0);
        check("SRLI",   IA(7'h00, 3'd5),        14'b1_0_1_0110_0_0_00_0_0_0);
        check("SRAI",   IA(7'h20, 3'd5),        14'b1_0_1_0111_0_0_00_0_0_0);
        check("LB",     L(3'd0),                14'b1_0_1_0000_1_0_01_0_0_0);
        check("LH",     L(3'd1),                14'b1_0_1_0000_1_0_01_0_0_0);
        check("LW",     L(3'd2),                14'b1_0_1_0000_1_0_01_0_0_0);
        check("LBU",    L(3'd4),                14'b1_0_1_0000_1_0_01_0_0_0);
        check("LHU",    L(3'd5),                14'b1_0_1_0000_1_0_01_0_0_0);
        check("SB",     ST(3'd0),               14'b0_0_1_0000_0_1_00_0_0_0);
        check("SH",     ST(3'd1),               14'b0_0_1_0000_0_1_00_0_0_0);
        check("SW",     ST(3'd2),               14'b0_0_1_0000_0_1_00_0_0_0);
        check("BEQ",    BR(3'd0),               14'b0_0_0_0001_0_0_00_1_0_0);
        check("BNE",    BR(3'd1),               14'b0_0_0_0001_0_0_00_1_0_0);
        check("BLT",    BR(3'd4),               14'b0_0_0_0011_0_0_00_1_0_0);
        check("BGE",    BR(3'd5),               14'b0_0_0_0011_0_0_00_1_0_0);
        check("BLTU",   BR(3'd6),               14'b0_0_0_0100_0_0_00_1_0_0);
        check("BGEU",   BR(3'd7),               14'b0_0_0_0100_0_0_00_1_0_0);
        check("LUI",    32'h123452B7,           14'b1_0_1_1111_0_0_00_0_0_0);
        check("AUIPC",  32'h12345297,           14'b1_1_1_0000_0_0_00_0_0_0);
        check("JAL",    32'h008002EF,           14'b1_0_0_0000_0_0_10_0_1_0);
        check("JALR",   32'h008302E7,           14'b1_0_1_0000_0_0_10_0_0_1);
        check("FENCE",  32'h0FF0000F,           14'b0_0_0_0000_0_0_00_0_0_0);
        check("ECALL",  32'h00000073,           14'b0_0_0_0000_0_0_00_0_0_0);
        if (!ecall)  begin errors = errors + 1; $display("FAIL ecall not flagged");  end
        check("EBREAK", 32'h00100073,           14'b0_0_0_0000_0_0_00_0_0_0);
        if (!ebreak) begin errors = errors + 1; $display("FAIL ebreak not flagged"); end

        check_illegal(32'h0000_0000);
        check_illegal(32'hFFFF_FFFF);
        check_illegal(R(7'h01, 3'd0));          // MUL: the M extension is out of scope
        check_illegal(R(7'h20, 3'd7));
        check_illegal(IA(7'h20, 3'd1));
        check_illegal(L(3'd3));
        check_illegal(ST(3'd3));
        check_illegal(BR(3'd2));

        check_imm(32'h00130293, 32'h0000_0001); // addi x5,x6,1 (ISA_Spec section 3)
        check_imm(32'hFFF30293, 32'hFFFF_FFFF); // addi x5,x6,-1
        check_imm(32'hFE732E23, 32'hFFFF_FFFC); // sw   x7,-4(x6)
        check_imm(32'hFE731CE3, 32'hFFFF_FFF8); // bne  x6,x7,-8
        check_imm(32'h123452B7, 32'h1234_5000); // lui  x5,0x12345
        check_imm(32'hFF1FF0EF, 32'hFFFF_FFF0); // jal  x1,-16

        if (errors == 0) $display("CONTROL TEST: ALL %0d CHECKS PASSED", checks);
        else             $display("CONTROL TEST: %0d FAILURE(S)", errors);
        $finish;
    end

endmodule
