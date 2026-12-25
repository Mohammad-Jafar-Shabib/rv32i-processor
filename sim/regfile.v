// regfile.v — 32 x 32-bit register file: two combinational read ports and one
// write port clocked on the rising edge. x0 always reads zero.
//
// Reset clears every register except sp and gp, which take the start values
// RARS uses in its "compact, text at 0" memory layout.

`timescale 1ns/1ps

module regfile (
    input  wire        clk,
    input  wire        rst,
    input  wire        we,
    input  wire [4:0]  rs1,
    input  wire [4:0]  rs2,
    input  wire [4:0]  rd,
    input  wire [31:0] wdata,
    output wire [31:0] rdata1,
    output wire [31:0] rdata2
);

    reg [31:0] regs [0:31];
    integer i;

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1)
                regs[i] <= 32'b0;
            regs[2] <= 32'h0000_3FFC;   // sp
            regs[3] <= 32'h0000_1800;   // gp
        end else if (we && rd != 5'd0) begin
            regs[rd] <= wdata;
        end
    end

    assign rdata1 = (rs1 == 5'd0) ? 32'b0 : regs[rs1];
    assign rdata2 = (rs2 == 5'd0) ? 32'b0 : regs[rs2];

endmodule
