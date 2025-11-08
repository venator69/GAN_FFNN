`timescale 1ns/1ps

module tb_systolic;

    // Testbench signals
    reg signed [31:0] tb_x1, tb_x2, tb_x3, tb_x4;
    wire signed [31:0] tb_y1, tb_y2, tb_y3, tb_y4;
    
    // Internal wires untuk debug
    wire signed [31:0] l1_y1, l1_y2, l1_y3, l1_y4;
    wire signed [31:0] l2_y1, l2_y2;
    wire signed [31:0] l3_y1;
    wire signed [31:0] l4_y1;
    wire signed [31:0] l5_y1;
    wire signed [31:0] l6_y1, l6_y2;
    wire signed [31:0] l7_y1, l7_y2, l7_y3, l7_y4;

    // top_level
    top_level tb_top_level (
        .x1(tb_x1), .x2(tb_x2), .x3(tb_x3), .x4(tb_x4),
        .y1(tb_y1), .y2(tb_y2), .y3(tb_y3), .y4(tb_y4),
        .l1_y1(l1_y1), .l1_y2(l1_y2), .l1_y3(l1_y3), .l1_y4(l1_y4),
        .l2_y1(l2_y1), .l2_y2(l2_y2),
        .l3_y1(l3_y1),
        .l4_y1(l4_y1),
        .l5_y1(l5_y1),
        .l6_y1(l6_y1), .l6_y2(l6_y2),
        .l7_y1(l7_y1), .l7_y2(l7_y2), .l7_y3(l7_y3), .l7_y4(l7_y4)
    );

    initial begin
        // Inputs
        tb_x1 = 32'sd0;
        tb_x2 = 32'sd1;
        tb_x3 = 32'sd1;
        tb_x4 = 32'sd0;

        // Dump VCD
        $dumpfile("combi_GAN.vcd");   
        $dumpvars(0, tb_top_level);

        #1000;  // beri waktu 1ns agar output ter-update
        $display("Inputs: %d %d %d %d", tb_x1, tb_x2, tb_x3, tb_x4);
        $display("Layer1: y=%d %d %d %d", l1_y1, l1_y2, l1_y3, l1_y4);
        $display("Layer2: y=%d %d", l2_y1, l2_y2);
        $display("Layer3: y=%d", l3_y1);
        $display("Layer4: y=%d", l4_y1);
        $display("Layer5: y=%d", l5_y1);
        $display("Layer6: y=%d %d", l6_y1, l6_y2);
        $display("Layer7: y=%d %d %d %d", l7_y1, l7_y2, l7_y3, l7_y4);
        $display("Outputs: %d %d %d %d", tb_y1, tb_y2, tb_y3, tb_y4);

        #1000;
        $finish;
    end


endmodule
