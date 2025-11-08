`timescale 1ns/1ps

module top_level (
    input  wire clk,
    input  wire rst,
    input  wire signed [31:0] x1, x2, x3, x4,    // 4 input neuron
    output wire signed [31:0] y1, y2, y3, y4,    // 4 output neuron
    // output hidden layer utk debug
    output wire signed [31:0] l1_y1, l1_y2, l1_y3, l1_y4,
    output wire signed [31:0] l2_y1, l2_y2,
    output wire signed [31:0] l3_y1,
    output wire signed [31:0] l4_y1,
    output wire signed [31:0] l5_y1,
    output wire signed [31:0] l6_y1, l6_y2,
    output wire signed [31:0] l7_y1, l7_y2, l7_y3, l7_y4
);

    // ===== weight dan bias =====
    // Layer 1
    localparam signed [31:0] L1_W11 = 32'sd6,  L1_W12 = 32'sd21, L1_W13 = 32'sd3,  L1_W14 = 32'sd18;
    localparam signed [31:0] L1_W21 = -32'sd3, L1_W22 = 32'sd16, L1_W23 = -32'sd3, L1_W24 = 32'sd12;
    localparam signed [31:0] L1_W31 = 32'sd5,  L1_W32 = -32'sd6, L1_W33 = -32'sd15,L1_W34 = -32'sd4;
    localparam signed [31:0] L1_W41 = -32'sd16,L1_W42 = -32'sd9, L1_W43 = -32'sd17,L1_W44 = -32'sd8;
    localparam signed [31:0] L1_B1  = 32'sd1,  L1_B2  = 32'sd0,  L1_B3  = 32'sd2,  L1_B4  = -32'sd1;

    // Layer 2 (2×4 + bias)
    localparam signed [31:0] L2_W11 = 32'sd4,  L2_W12 = 32'sd14, L2_W13 = 32'sd8,  L2_W14 = 32'sd15;
    localparam signed [31:0] L2_W21 = -32'sd14,L2_W22 = 32'sd14, L2_W23 = 32'sd9,  L2_W24 = 32'sd15;
    localparam signed [31:0] L2_B1  = 32'sd1,  L2_B2  = 32'sd4;

    // Layer 3 (1×2 + bias)
    localparam signed [31:0] L3_W11 = 32'sd14, L3_W12 = 32'sd6,  L3_B1  = 32'sd5;

    // Layer 4 (1×1 + bias)
    localparam signed [31:0] L4_W11 = 32'sd7,  L4_B1  = 32'sd10;
    
    // Layer 5 (1×1 + bias)
    localparam signed [31:0] L5_W11 = 32'sd1,  L5_B1  = -32'sd4;

    // Layer 6 (2×1 + bias)
    localparam signed [31:0] L6_W11 = -32'sd8, L6_W21 = 32'sd14, L6_B1 = 32'sd20, L6_B2 = 32'sd0;

    // Layer 7 (4×2 + bias)
    localparam signed [31:0] L7_W11 = 32'sd4,  L7_W12 = -32'sd14;
    localparam signed [31:0] L7_W21 = 32'sd14, L7_W22 = 32'sd14;
    localparam signed [31:0] L7_W31 = 32'sd8,  L7_W32 = 32'sd9;
    localparam signed [31:0] L7_W41 = 32'sd15, L7_W42 = 32'sd15;
    localparam signed [31:0] L7_B1  = 32'sd5,  L7_B2  = 32'sd3,  L7_B3  = 32'sd1,  L7_B4  = 32'sd2;

    // Layer 8 (4×4 + bias)
    localparam signed [31:0] L8_W11 = 32'sd11, L8_W12 = -32'sd7,  L8_W13 = 32'sd10, L8_W14 = -32'sd7;
    localparam signed [31:0] L8_W21 = 32'sd9,  L8_W22 = -32'sd6,  L8_W23 = 32'sd11, L8_W24 = -32'sd7;
    localparam signed [31:0] L8_W31 = 32'sd10, L8_W32 = -32'sd15, L8_W33 = -32'sd5,  L8_W34 = 32'sd7;
    localparam signed [31:0] L8_W41 = 32'sd1,  L8_W42 = 32'sd17, L8_W43 = 32'sd4,  L8_W44 = 32'sd12;
    localparam signed [31:0] L8_B1  = -32'sd10, L8_B2 = 32'sd10,  L8_B3 = 32'sd10,  L8_B4 = -32'sd10;

    // Konstanta nol untuk padding
    localparam signed [31:0] Z = 32'sd0;

    // ========= Layer 1: 4×4 + bias -> 4 output =========
    systolic layer1_inst (
        .clk(clk), .rst(rst),
        .x1(x1), .x2(x2), .x3(x3), .x4(x4),
        .b1(L1_B1), .b2(L1_B2), .b3(L1_B3), .b4(L1_B4),
        .w11(L1_W11), .w12(L1_W12), .w13(L1_W13), .w14(L1_W14),
        .w21(L1_W21), .w22(L1_W22), .w23(L1_W23), .w24(L1_W24),
        .w31(L1_W31), .w32(L1_W32), .w33(L1_W33), .w34(L1_W34),
        .w41(L1_W41), .w42(L1_W42), .w43(L1_W43), .w44(L1_W44),
        .y1(l1_y1), .y2(l1_y2), .y3(l1_y3), .y4(l1_y4)
    );

    // ========= Layer 2: 2×4 + bias -> 2 output (baris 3-4 di-nol-kan) =========
    wire signed [31:0] l2_dump3, l2_dump4;
    systolic layer2_inst (
        .clk(clk), .rst(rst),
        .x1(l1_y1), .x2(l1_y2), .x3(l1_y3), .x4(l1_y4),
        .b1(L2_B1), .b2(L2_B2), .b3(Z), .b4(Z),
        .w11(L2_W11), .w12(L2_W12), .w13(L2_W13), .w14(L2_W14),
        .w21(L2_W21), .w22(L2_W22), .w23(L2_W23), .w24(L2_W24),
        .w31(Z), .w32(Z), .w33(Z), .w34(Z),
        .w41(Z), .w42(Z), .w43(Z), .w44(Z),
        .y1(l2_y1), .y2(l2_y2), .y3(l2_dump3), .y4(l2_dump4)
    );

    // ========= Layer 3: 1×2 + bias -> 1 output (gunakan x1,x2; sisanya nol) =========
    wire signed [31:0] l3_dump2, l3_dump3, l3_dump4;
    systolic layer3_inst (
        .clk(clk), .rst(rst),
        .x1(l2_y1), .x2(l2_y2), .x3(Z), .x4(Z),
        .b1(L3_B1), .b2(Z), .b3(Z), .b4(Z),
        .w11(L3_W11), .w12(L3_W12), .w13(Z), .w14(Z),
        .w21(Z), .w22(Z), .w23(Z), .w24(Z),
        .w31(Z), .w32(Z), .w33(Z), .w34(Z),
        .w41(Z), .w42(Z), .w43(Z), .w44(Z),
        .y1(l3_y1), .y2(l3_dump2), .y3(l3_dump3), .y4(l3_dump4)
    );

    // ========= Layer 4: 1×1 + bias -> 1 output =========
    wire signed [31:0] l4_dump2, l4_dump3, l4_dump4;
    systolic layer4_inst (
        .clk(clk), .rst(rst),
        .x1(l3_y1), .x2(Z), .x3(Z), .x4(Z),
        .b1(L4_B1), .b2(Z), .b3(Z), .b4(Z),
        .w11(L4_W11), .w12(Z), .w13(Z), .w14(Z),
        .w21(Z), .w22(Z), .w23(Z), .w24(Z),
        .w31(Z), .w32(Z), .w33(Z), .w34(Z),
        .w41(Z), .w42(Z), .w43(Z), .w44(Z),
        .y1(l4_y1), .y2(l4_dump2), .y3(l4_dump3), .y4(l4_dump4)
    );

    // ========= Layer 5: 1×1 + bias -> 1 output =========
    wire signed [31:0] l5_dump2, l5_dump3, l5_dump4;
    systolic layer5_inst (
        .clk(clk), .rst(rst),
        .x1(l4_y1), .x2(Z), .x3(Z), .x4(Z),
        .b1(L5_B1), .b2(Z), .b3(Z), .b4(Z),
        .w11(L5_W11), .w12(Z), .w13(Z), .w14(Z),
        .w21(Z), .w22(Z), .w23(Z), .w24(Z),
        .w31(Z), .w32(Z), .w33(Z), .w34(Z),
        .w41(Z), .w42(Z), .w43(Z), .w44(Z),
        .y1(l5_y1), .y2(l5_dump2), .y3(l5_dump3), .y4(l5_dump4)
    );

    // ========= Layer 6: 2×1 + bias -> 2 output (x1 saja dipakai) =========
    wire signed [31:0] l6_dump3, l6_dump4;
    systolic layer6_inst (
        .clk(clk), .rst(rst),
        .x1(l5_y1), .x2(Z), .x3(Z), .x4(Z),
        .b1(L6_B1), .b2(L6_B2), .b3(Z), .b4(Z),
        .w11(L6_W11), .w12(Z), .w13(Z), .w14(Z),
        .w21(L6_W21), .w22(Z), .w23(Z), .w24(Z),
        .w31(Z), .w32(Z), .w33(Z), .w34(Z),
        .w41(Z), .w42(Z), .w43(Z), .w44(Z),
        .y1(l6_y1), .y2(l6_y2), .y3(l6_dump3), .y4(l6_dump4)
    );

    // ========= Layer 7: 4×2 + bias -> 4 output (pakai x1,x2) =========
    systolic layer7_inst (
        .clk(clk), .rst(rst),
        .x1(l6_y1), .x2(l6_y2), .x3(Z), .x4(Z),
        .b1(L7_B1), .b2(L7_B2), .b3(L7_B3), .b4(L7_B4),
        .w11(L7_W11), .w12(L7_W12), .w13(Z), .w14(Z),
        .w21(L7_W21), .w22(L7_W22), .w23(Z), .w24(Z),
        .w31(L7_W31), .w32(L7_W32), .w33(Z), .w34(Z),
        .w41(L7_W41), .w42(L7_W42), .w43(Z), .w44(Z),
        .y1(l7_y1), .y2(l7_y2), .y3(l7_y3), .y4(l7_y4)
    );

    // ========= Layer 8: 4×4 + bias -> 4 output =========
    systolic layer8_inst (
        .clk(clk), .rst(rst),
        .x1(l7_y1), .x2(l7_y2), .x3(l7_y3), .x4(l7_y4),
        .b1(L8_B1), .b2(L8_B2), .b3(L8_B3), .b4(L8_B4),
        .w11(L8_W11), .w12(L8_W12), .w13(L8_W13), .w14(L8_W14),
        .w21(L8_W21), .w22(L8_W22), .w23(L8_W23), .w24(L8_W24),
        .w31(L8_W31), .w32(L8_W32), .w33(L8_W33), .w34(L8_W34),
        .w41(L8_W41), .w42(L8_W42), .w43(L8_W43), .w44(L8_W44),
        .y1(y1), .y2(y2), .y3(y3), .y4(y4)
    );

endmodule
