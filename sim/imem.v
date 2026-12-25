// imem.v — 4 KiB instruction RAM at 0x0000_0000, combinational read.
// Load a program with +IMEM=<file.hex>; unloaded words are NOPs.

`timescale 1ns/1ps

module imem (
    input  wire [31:0] addr,
    output wire [31:0] instr
);

    reg [31:0] mem [0:1023];
    reg [8*128-1:0] file;
    integer i;

    initial begin
        for (i = 0; i < 1024; i = i + 1)
            mem[i] = 32'h0000_0013;               // addi x0, x0, 0
        if ($value$plusargs("IMEM=%s", file))
            $readmemh(file, mem);
    end

    // A misaligned or out-of-range fetch returns 0, which decodes as illegal.
    wire valid = (addr[31:12] == 20'b0) && (addr[1:0] == 2'b00);
    assign instr = valid ? mem[addr[11:2]] : 32'b0;

endmodule
