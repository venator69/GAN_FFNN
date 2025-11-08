`timescale 1ns/1ps

module tb_systolic;
    reg  clk, rst;
    reg  signed [31:0] x1, x2, x3, x4;
    reg  signed [31:0] b1, b2, b3, b4;
    reg  signed [31:0] w11, w12, w13, w14;
    reg  signed [31:0] w21, w22, w23, w24;
    reg  signed [31:0] w31, w32, w33, w34;
    reg  signed [31:0] w41, w42, w43, w44;
    wire signed [31:0] y1, y2, y3, y4;

    // Instantiate the systolic array (32-bit version)
    systolic uut (
        .clk(clk), .rst(rst),
        .x1(x1), .x2(x2), .x3(x3), .x4(x4),
        .b1(b1), .b2(b2), .b3(b3), .b4(b4),
        .w11(w11), .w12(w12), .w13(w13), .w14(w14),
        .w21(w21), .w22(w22), .w23(w23), .w24(w24),
        .w31(w31), .w32(w32), .w33(w33), .w34(w34),
        .w41(w41), .w42(w42), .w43(w43), .w44(w44),
        .y1(y1), .y2(y2), .y3(y3), .y4(y4)
    );

    // Clock generator
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 10 ns period
    end

    // Stimulus
    initial begin
        $display("=== Starting Systolic 32-bit Test ===");
        rst = 1;
        x1 = 0; x2 = 0; x3 = 0; x4 = 0;
        b1 = 0; b2 = 0; b3 = 0; b4 = 0;
        {w11,w12,w13,w14,
        w21,w22,w23,w24,
        w31,w32,w33,w34,
        w41,w42,w43,w44} = 0;

        #20;   // reset for 2 clock cycles
        rst = 0;

        // Apply inputs
        x1 = 1; x2 = 2; x3 = 3; x4 = 4;
        b1 = 10; b2 = 20; b3 = 30; b4 = 40;

        // Identity matrix weights
        w11=1; w12=0; w13=0; w14=0;
        w21=0; w22=1; w23=0; w24=0;
        w31=0; w32=0; w33=1; w34=0;
        w41=0; w42=0; w43=0; w44=1;

        // Run for enough cycles to flush pipeline
        #200;

        $display("\n=== Expected outputs ===");
        $display("y1 = 11");
        $display("y2 = 22");
        $display("y3 = 33");
        $display("y4 = 44");

        $display("\n=== Actual outputs ===");
        $display("y1 = %d", y1);
        $display("y2 = %d", y2);
        $display("y3 = %d", y3);
        $display("y4 = %d", y4);

        #20;
        $finish;
    end
endmodule
