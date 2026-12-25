// tb_regfile.v — self-checking register file testbench: reset values, dual
// read, write enable, and x0 hardwired to zero.

`timescale 1ns/1ps

module tb_regfile;

    reg         clk = 1'b0, rst = 1'b1, we = 1'b0;
    reg  [4:0]  rs1 = 0, rs2 = 0, rd = 0;
    reg  [31:0] wdata = 0;
    wire [31:0] rdata1, rdata2;

    regfile dut (.clk(clk), .rst(rst), .we(we), .rs1(rs1), .rs2(rs2), .rd(rd),
                 .wdata(wdata), .rdata1(rdata1), .rdata2(rdata2));

    always #5 clk = ~clk;

    integer errors = 0, checks = 0, i;

    function [31:0] pattern(input integer n);
        pattern = (n == 0) ? 32'b0 : (32'hA5A5_0000 + n * 32'h0000_0101);
    endfunction

    task check(input [31:0] want1, input [31:0] want2);
        begin
            #1 checks = checks + 1;
            if (rdata1 !== want1 || rdata2 !== want2) begin
                errors = errors + 1;
                $display("FAIL x%0d=%h (want %h)  x%0d=%h (want %h)",
                         rs1, rdata1, want1, rs2, rdata2, want2);
            end
        end
    endtask

    initial begin
        if ($test$plusargs("VCD")) begin
            $dumpfile("work/tb_regfile.vcd");
            $dumpvars(0, tb_regfile);
        end

        repeat (2) @(negedge clk);
        rst = 1'b0;
        for (i = 0; i < 32; i = i + 1) begin                      // reset values
            rs1 = i; rs2 = 0;
            check((i == 2) ? 32'h3FFC : (i == 3) ? 32'h1800 : 32'b0, 32'b0);
        end

        for (i = 0; i < 32; i = i + 1) begin                      // write all, x0 included
            @(negedge clk);
            we = 1'b1; rd = i; wdata = (i == 0) ? 32'hDEAD_BEEF : pattern(i);
            rs1 = i; rs2 = 0;
            @(posedge clk);
            check(pattern(i), 32'b0);                             // visible after the edge
        end
        @(negedge clk) we = 1'b0;

        for (i = 0; i < 32; i = i + 1) begin                      // both ports at once
            rs1 = i; rs2 = 31 - i;
            check(pattern(i), pattern(31 - i));
        end

        @(negedge clk);                                           // we = 0 must not write
        rd = 5; wdata = 32'hFFFF_FFFF; rs1 = 5; rs2 = 5;
        @(posedge clk);
        check(pattern(5), pattern(5));

        if (errors == 0) $display("REGFILE TEST: ALL %0d CHECKS PASSED", checks);
        else             $display("REGFILE TEST: %0d FAILURE(S)", errors);
        $finish;
    end

endmodule
