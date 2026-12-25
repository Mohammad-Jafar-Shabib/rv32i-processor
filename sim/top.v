// top.v — RV32I processor, Phase 2: single-cycle datapath (CPI = 1.0).
//
// Every instruction is fetched, decoded, executed and written back in one clock.
// An illegal instruction, a bad memory access or EBREAK stops the processor.
// ECALL changes no state here; the testbench implements the RARS syscalls.
//
// TODO Phase 3: pipeline registers (IF/ID/EX/MEM/WB), forwarding, hazard unit,
//               direct-mapped cache

`timescale 1ns/1ps

module top (
    input  wire        clk,
    input  wire        rst,   // synchronous, active-high
    output wire [31:0] pc     // observable program counter (PC)
);

    // ---- Fetch -------------------------------------------------------------
    reg  [31:0] pc_r;
    reg         halted;
    wire [31:0] instr;
    wire [31:0] pc_plus4 = pc_r + 32'd4;

    imem u_imem (.addr(pc_r), .instr(instr));

    // ---- Decode ------------------------------------------------------------
    wire        reg_write, alu_src_a, alu_src_b, mem_read, mem_write;
    wire        branch, jal, jalr, ecall, ebreak, illegal;
    wire [3:0]  alu_ctrl;
    wire [2:0]  imm_type;
    wire [1:0]  wb_sel;
    wire [31:0] imm, rs1_data, rs2_data;
    reg  [31:0] wb_data;

    control u_control (
        .instr(instr), .reg_write(reg_write), .alu_src_a(alu_src_a),
        .alu_src_b(alu_src_b), .alu_ctrl(alu_ctrl), .imm_type(imm_type),
        .mem_read(mem_read), .mem_write(mem_write), .wb_sel(wb_sel),
        .branch(branch), .jal(jal), .jalr(jalr),
        .ecall(ecall), .ebreak(ebreak), .illegal(illegal)
    );

    imm_gen u_imm_gen (.instr(instr), .imm_type(imm_type), .imm(imm));

    wire mem_fault;
    wire trap   = illegal || mem_fault;
    wire run    = !rst && !halted && !trap;     // instruction may change state
    wire reg_we = reg_write && run;

    regfile u_regfile (
        .clk(clk), .rst(rst), .we(reg_we),
        .rs1(instr[19:15]), .rs2(instr[24:20]), .rd(instr[11:7]),
        .wdata(wb_data), .rdata1(rs1_data), .rdata2(rs2_data)
    );

    // ---- Execute -----------------------------------------------------------
    wire [31:0] alu_a = alu_src_a ? pc_r : rs1_data;
    wire [31:0] alu_b = alu_src_b ? imm  : rs2_data;
    wire [31:0] alu_result;
    wire        zero, sign, overflow;

    alu u_alu (
        .a(alu_a), .b(alu_b), .ctrl(alu_ctrl), .result(alu_result),
        .zero(zero), .sign(sign), .overflow(overflow)
    );

    // ---- Memory ------------------------------------------------------------
    wire [31:0] mem_rdata;

    dmem u_dmem (
        .clk(clk), .mem_read(mem_read && !illegal), .mem_write(mem_write && !illegal && !rst && !halted),
        .funct3(instr[14:12]), .addr(alu_result), .wdata(rs2_data),
        .rdata(mem_rdata), .fault(mem_fault)
    );

    // ---- Write-back --------------------------------------------------------
    always @(*) begin
        case (wb_sel)
            2'd1:    wb_data = mem_rdata;
            2'd2:    wb_data = pc_plus4;
            default: wb_data = alu_result;
        endcase
    end

    // ---- Next PC -----------------------------------------------------------
    // BEQ/BNE test Zero after SUB. BLT/BGE/BLTU/BGEU test bit 0 of SLT/SLTU.
    // funct3[0] inverts the condition (BNE, BGE, BGEU).
    wire cond  = instr[14] ? alu_result[0] : zero;
    wire taken = branch && (cond ^ instr[12]);

    wire [31:0] pc_target = pc_r + imm;
    wire [31:0] next_pc   = jalr           ? {alu_result[31:1], 1'b0} :
                            (jal || taken) ? pc_target : pc_plus4;

    always @(posedge clk) begin
        if (rst) begin
            pc_r   <= 32'h0000_0000;   // reset vector
            halted <= 1'b0;
        end else if (trap || ebreak) begin
            halted <= 1'b1;            // PC stays on the stopping instruction
        end else if (!halted) begin
            pc_r   <= next_pc;
        end
    end

    assign pc = pc_r;

endmodule
