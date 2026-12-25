// dmem.v — 8 KiB data RAM at 0x0000_2000..0x0000_3FFF, little-endian.
// Combinational read, write on the rising edge. funct3 selects the access size
// and load extension. Optional initial contents: +DMEM=<file.hex>.

`timescale 1ns/1ps

module dmem (
    input  wire        clk,
    input  wire        mem_read,
    input  wire        mem_write,
    input  wire [2:0]  funct3,
    input  wire [31:0] addr,
    input  wire [31:0] wdata,
    output reg  [31:0] rdata,
    output wire        fault      // misaligned or out-of-range access
);

    reg [31:0] mem [0:2047];
    reg [8*128-1:0] file;
    integer i;

    initial begin
        for (i = 0; i < 2048; i = i + 1)
            mem[i] = 32'b0;
        if ($value$plusargs("DMEM=%s", file))
            $readmemh(file, mem);
    end

    wire [1:0] size       = funct3[1:0];                       // 0: byte, 1: half, 2: word
    wire       misaligned = (size == 2'd1 && addr[0]) || (size == 2'd2 && addr[1:0] != 2'b00);
    wire       in_range   = (addr[31:13] == 19'd1);
    assign fault = (mem_read || mem_write) && (misaligned || !in_range);

    // ---- Load path ---------------------------------------------------------
    wire [31:0] word    = mem[addr[12:2]];
    wire [31:0] shifted = word >> {addr[1:0], 3'b000};

    always @(*) begin
        case (funct3)
            3'b000:  rdata = {{24{shifted[7]}},  shifted[7:0]};    // LB
            3'b001:  rdata = {{16{shifted[15]}}, shifted[15:0]};   // LH
            3'b100:  rdata = {24'b0, shifted[7:0]};                // LBU
            3'b101:  rdata = {16'b0, shifted[15:0]};               // LHU
            default: rdata = word;                                 // LW
        endcase
    end

    // ---- Store path --------------------------------------------------------
    wire [3:0]  lanes   = (size == 2'd0) ? 4'b0001 : (size == 2'd1) ? 4'b0011 : 4'b1111;
    wire [3:0]  byte_en = lanes << addr[1:0];
    wire [31:0] aligned = wdata << {addr[1:0], 3'b000};

    always @(posedge clk) begin
        if (mem_write && !fault) begin
            if (byte_en[0]) mem[addr[12:2]][7:0]   <= aligned[7:0];
            if (byte_en[1]) mem[addr[12:2]][15:8]  <= aligned[15:8];
            if (byte_en[2]) mem[addr[12:2]][23:16] <= aligned[23:16];
            if (byte_en[3]) mem[addr[12:2]][31:24] <= aligned[31:24];
        end
    end

endmodule
