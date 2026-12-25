// tb_alu.v — self-checking ALU testbench: directed corner cases, then random
// operands compared with an independent behavioural model.

`timescale 1ns/1ps

module tb_alu;

    reg  [31:0] a, b;
    reg  [3:0]  ctrl;
    wire [31:0] result;
    wire        zero, sign, overflow;

    alu dut (.a(a), .b(b), .ctrl(ctrl), .result(result),
             .zero(zero), .sign(sign), .overflow(overflow));

    integer errors = 0, checks = 0, i, op, seed = 401331;
    reg [31:0]        model;
    reg signed [32:0] wide;
    reg               model_ovf;

    task check(input [31:0] want, input want_ovf);
        begin
            #5;
            checks = checks + 1;
            if (result !== want || zero !== (want == 0) || sign !== want[31] || overflow !== want_ovf) begin
                errors = errors + 1;
                $display("FAIL ctrl=%b a=%h b=%h: result=%h z=%b s=%b v=%b, expected %h v=%b",
                         ctrl, a, b, result, zero, sign, overflow, want, want_ovf);
            end
            #5;
        end
    endtask

    task directed(input [3:0] c, input [31:0] x, input [31:0] y, input [31:0] want, input want_ovf);
        begin
            ctrl = c; a = x; b = y;
            check(want, want_ovf);
        end
    endtask

    initial begin
        if ($test$plusargs("VCD")) begin
            $dumpfile("work/tb_alu.vcd");
            $dumpvars(0, tb_alu);
        end

        //       ctrl     a              b              result         overflow
        directed(4'b0000, 32'd6,         32'd7,         32'd13,        1'b0);  // ADD
        directed(4'b0000, 32'h7FFFFFFF,  32'd1,         32'h80000000,  1'b1);  // ADD overflow
        directed(4'b0001, 32'd48,        32'd6,         32'd42,        1'b0);  // SUB
        directed(4'b0001, 32'd9,         32'd9,         32'd0,         1'b0);  // SUB zero
        directed(4'b0001, 32'h80000000,  32'd1,         32'h7FFFFFFF,  1'b1);  // SUB overflow
        directed(4'b0010, 32'd6,         32'd3,         32'd48,        1'b0);  // SLL
        directed(4'b0011, 32'hFFFFFFFF,  32'd1,         32'd1,         1'b0);  // SLT  -1 < 1
        directed(4'b0100, 32'hFFFFFFFF,  32'd1,         32'd0,         1'b0);  // SLTU
        directed(4'b0101, 32'hF0F0F0F0,  32'hFF00FF00,  32'h0FF00FF0,  1'b0);  // XOR
        directed(4'b0110, 32'h80000000,  32'd4,         32'h08000000,  1'b0);  // SRL
        directed(4'b0111, 32'h80000000,  32'd4,         32'hF8000000,  1'b0);  // SRA
        directed(4'b1000, 32'hF0F0F0F0,  32'h0F0F0F0F,  32'hFFFFFFFF,  1'b0);  // OR
        directed(4'b1001, 32'hF0F0F0F0,  32'hFF00FF00,  32'hF000F000,  1'b0);  // AND
        directed(4'b1111, 32'd123,       32'h12345000,  32'h12345000,  1'b0);  // PASS B
        directed(4'b0011, 32'h80000000,  32'h7FFFFFFF,  32'd1,         1'b0);  // SLT across overflow

        for (i = 0; i < 1000; i = i + 1) begin
            for (op = 0; op < 10; op = op + 1) begin
                a = $random(seed);
                b = $random(seed);
                if (i % 8 == 0) b = a;
                ctrl = op;
                model_ovf = 1'b0;
                case (op)
                    0: begin
                        wide = $signed(a) + $signed(b);
                        model = a + b; model_ovf = (wide != $signed(model));
                    end
                    1: begin
                        wide = $signed(a) - $signed(b);
                        model = a - b; model_ovf = (wide != $signed(model));
                    end
                    2: model = a << b[4:0];
                    3: model = ($signed(a) < $signed(b)) ? 1 : 0;
                    4: model = (a < b) ? 1 : 0;
                    5: model = a ^ b;
                    6: model = a >> b[4:0];
                    7: model = $signed(a) >>> b[4:0];
                    8: model = a | b;
                    default: model = a & b;
                endcase
                check(model, model_ovf);
            end
        end

        if (errors == 0) $display("ALU TEST: ALL %0d CHECKS PASSED", checks);
        else             $display("ALU TEST: %0d FAILURE(S)", errors);
        $finish;
    end

endmodule
