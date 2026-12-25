// tb_trap.v — checks that illegal instructions, bad memory accesses and EBREAK
// stop the processor without changing registers or data RAM, and that FENCE is
// a no-op.

`timescale 1ns/1ps

module tb_trap;

    reg         clk = 1'b0, rst = 1'b1;
    wire [31:0] pc;
    top dut (.clk(clk), .rst(rst), .pc(pc));
    always #5 clk = ~clk;

    integer errors = 0, checks = 0;

    // Program: x5 = 0x2000; <code>; x6 = 1; sw x5, 0(x5). If <code> stops the
    // processor, PC stays at 4, x6 stays 0 and the first RAM words stay 0.
    task run(input [8*20-1:0] name, input [31:0] code, input stops);
        begin
            @(negedge clk) rst = 1'b1;
            dut.u_imem.mem[0] = 32'h000022B7;   // lui  x5, 0x2
            dut.u_imem.mem[1] = code;
            dut.u_imem.mem[2] = 32'h00100313;   // addi x6, x0, 1
            dut.u_imem.mem[3] = 32'h0052A023;   // sw   x5, 0(x5)
            dut.u_dmem.mem[0] = 32'b0;
            dut.u_dmem.mem[1] = 32'b0;
            repeat (2) @(negedge clk);
            rst = 1'b0;
            repeat (8) @(negedge clk);
            checks = checks + 1;
            if (dut.halted !== stops ||
                (stops  && (pc !== 32'd4 || dut.u_regfile.regs[6] !== 32'd0 || dut.u_regfile.regs[7] !== 32'd0 ||
                            dut.u_dmem.mem[0] !== 32'd0 || dut.u_dmem.mem[1] !== 32'd0)) ||
                (!stops && (pc !== 32'd32 || dut.u_regfile.regs[6] !== 32'd1 || dut.u_dmem.mem[0] !== 32'h2000))) begin
                errors = errors + 1;
                $display("FAIL %0s: halted=%b pc=%h x6=%h x7=%h mem0=%h", name, dut.halted, pc,
                         dut.u_regfile.regs[6], dut.u_regfile.regs[7], dut.u_dmem.mem[0]);
            end
        end
    endtask

    initial begin
        run("illegal word",     32'hFFFFFFFF, 1'b1);
        run("mul x7,x5,x5",     32'h025283B3, 1'b1);
        run("misaligned sw",    32'h0052A0A3, 1'b1);   // sw x5, 1(x5)
        run("misaligned lh",    32'h00129383, 1'b1);   // lh x7, 1(x5)
        run("out-of-range lw",  32'h00002383, 1'b1);   // lw x7, 0(x0)
        run("out-of-range sw",  32'h00502023, 1'b1);   // sw x5, 0(x0)
        run("ebreak",           32'h00100073, 1'b1);
        run("fence",            32'h0FF0000F, 1'b0);

        if (errors == 0) $display("TRAP TEST: ALL %0d CHECKS PASSED", checks);
        else             $display("TRAP TEST: %0d FAILURE(S)", errors);
        $finish;
    end

endmodule
