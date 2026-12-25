// tb_cpu.v — runs one program on the full processor.
//
//   vvp work/tb_cpu +IMEM=prog.text.hex [+DMEM=prog.data.hex]
//       +OUT=<file>    console output, instruction count and final state, RARS layout
//       +TRACE=<file>  one line per executed instruction
//       +VCD=<file>    waveform
//
// ECALL services (as in RARS): a7=1 print integer, 11 print char, 10 and 93 exit.

`timescale 1ns/1ps

module tb_cpu;

    localparam MAX_CYCLES = 100000;

    reg         clk = 1'b0, rst = 1'b1;
    wire [31:0] pc;
    top dut (.clk(clk), .rst(rst), .pc(pc));
    always #5 clk = ~clk;

    integer out = 0, trace = 0, cycles = 0, instret = 0, i;
    reg [8*128-1:0] file;

    wire [31:0] a0 = dut.u_regfile.regs[10];
    wire [31:0] a7 = dut.u_regfile.regs[17];

    task finish_run;
        begin
            $display("cycles=%0d instructions=%0d CPI=%0.2f", cycles, instret, 1.0 * cycles / instret);
            if (out) begin
                $fwrite(out, "\n%0d\n", instret - 1);   // RARS does not count the exit ecall
                for (i = 1; i < 32; i = i + 1)
                    $fwrite(out, "x%0d\t0x%08h\n", i, dut.u_regfile.regs[i]);
                for (i = 0; i < 2048; i = i + 1) begin
                    if (i % 4 == 0) $fwrite(out, "Mem[0x%08h]\t", 32'h2000 + i * 4);
                    $fwrite(out, "0x%08h\t", dut.u_dmem.mem[i]);
                    if (i % 4 == 3) $fwrite(out, "\n");
                end
                $fclose(out);
            end
            if (trace) $fclose(trace);
            $finish;
        end
    endtask

    initial begin
        if ($value$plusargs("OUT=%s", file))   out   = $fopen(file, "w");
        if ($value$plusargs("TRACE=%s", file)) trace = $fopen(file, "w");
        if ($value$plusargs("VCD=%s", file)) begin
            $dumpfile(file);
            $dumpvars(0, tb_cpu);
        end
        repeat (2) @(negedge clk);
        rst = 1'b0;
    end

    // Sample in the middle of the cycle, after the combinational logic settles
    // and before the rising edge commits the instruction.
    always @(negedge clk) if (!rst) begin
        #1;
        if (dut.trap) begin
            $display("ERROR: trap at pc=%h instr=%h illegal=%b mem_fault=%b",
                     pc, dut.instr, dut.illegal, dut.mem_fault);
            $finish;
        end
        cycles  = cycles + 1;
        instret = instret + 1;
        if (trace) begin
            $fwrite(trace, "%5d  pc=%h  instr=%h", cycles, pc, dut.instr);
            if (dut.reg_we && dut.instr[11:7] != 0)
                $fwrite(trace, "  x%0d <= %h", dut.instr[11:7], dut.wb_data);
            if (dut.mem_write)
                $fwrite(trace, "  mem[%h] <= %h", dut.alu_result, dut.rs2_data);
            if (dut.next_pc != dut.pc_plus4)
                $fwrite(trace, "  jump to %h", dut.next_pc);
            $fwrite(trace, "\n");
        end
        if (dut.ecall) begin
            case (a7)
                32'd1:  if (out) $fwrite(out, "%0d", $signed(a0)); else $write("%0d", $signed(a0));
                32'd11: if (out) $fwrite(out, "%c", a0[7:0]);      else $write("%c", a0[7:0]);
                32'd10, 32'd93: finish_run;
                default: begin
                    $display("ERROR: unsupported ecall a7=%0d", a7);
                    $finish;
                end
            endcase
        end
        if (dut.ebreak) finish_run;
        if (cycles == MAX_CYCLES) begin
            $display("ERROR: no exit after %0d cycles", cycles);
            $finish;
        end
    end

endmodule
