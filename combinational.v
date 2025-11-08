`timescale 1ns/1ps

module layer_1_and_Final (
    input  wire signed [31:0] x1, x2, x3, x4,    // 4 input neuron
    input  wire signed [31:0] w11, w12, w13, w14,
    input  wire signed [31:0] w21, w22, w23, w24,
    input  wire signed [31:0] w31, w32, w33, w34,
    input  wire signed [31:0] w41, w42, w43, w44,
    input  wire signed [31:0] b1, b2, b3, b4,
    output wire signed [31:0] y1, y2, y3, y4    // 4 output neuron
);

    wire signed [31:0] temp [3:0];
    assign temp[0] = x1 * w11 + x2 * w12 + x3 * w13 + x4 * w14 + b1;
    assign temp[1] = x1 * w21 + x2 * w22 + x3 * w23 + x4 * w24 + b2;
    assign temp[2] = x1 * w31 + x2 * w32 + x3 * w33 + x4 * w34 + b3;
    assign temp[3] = x1 * w41 + x2 * w42 + x3 * w43 + x4 * w44 + b4;
    assign y1 = (temp[0] > 0) ? temp[0] : 0;
    assign y2 = (temp[1] > 0) ? temp[1] : 0;
    assign y3 = (temp[2] > 0) ? temp[2] : 0;
    assign y4 = (temp[3] > 0) ? temp[3] : 0;
endmodule

module layer_2 (
    input  wire signed [31:0] x1, x2, x3, x4,    // 4 input neuron
    input  wire signed [31:0] b1, b2,
    input  wire signed [31:0] w11, w12, w13, w14,
    input  wire signed [31:0] w21, w22, w23, w24,
    output wire signed [31:0] y1, y2            // 2 output neuron
    
    
);
    wire signed [31:0] temp [1:0];
    assign temp[0] = x1 * w11 + x2 * w12 + x3 * w13 + x4 * w14 + b1;
    assign temp[1] = x1 * w21 + x2 * w22 + x3 * w23 + x4 * w24 + b2;
    assign y1 = (temp[0] > 0) ? temp[0] : 0;
    assign y2 = (temp[1] > 0) ? temp[1] : 0;
endmodule

module layer_3 (
    input  wire signed [31:0] x1, x2,       // 2 input neuron
    input  wire signed [31:0] w11, w12,
    input  wire signed [31:0] b1,
    output wire signed [31:0] y1            // 1 output neuron
);
    wire signed [31:0] temp;
    assign temp = x1 * w11 + x2 * w12 + b1;
    assign y1 = (temp > 0) ? temp : 0;
endmodule

module layer_4to5 (
    input  wire signed [31:0] x1,       // 1 input neuron
    input  wire signed [31:0] w11,
    input  wire signed [31:0] b1,
    output wire signed [31:0] y1            // 1 output neuron
);
    wire signed [31:0] temp;
    assign temp = x1 * w11 + b1;
    assign y1 = (temp > 0) ? temp : 0;
endmodule

module layer_6 (
    input  wire signed [31:0] x1,      // 1 input neuron
    input  wire signed [31:0] w11, w21,
    input  wire signed [31:0] b1, b2,
    output wire signed [31:0] y1, y2    // 2 output neuron
);
    wire signed [31:0] temp[1:0];
    assign temp[0] = x1 * w11 + b1; 
    assign temp[1] = x1 * w21 + b2;
    assign y1 = (temp[0] > 0) ? temp[0] : 0;
    assign y2 = (temp[1] > 0) ? temp[1] : 0;
endmodule

module layer_7 (
    input  wire signed [31:0] x1, x2,           // 2 input neuron
    input  wire signed [31:0] w11, w12,
    input  wire signed [31:0] w21, w22,
    input  wire signed [31:0] w31, w32,
    input  wire signed [31:0] w41, w42,
    input  wire signed [31:0] b1, b2, b3, b4,
    output wire signed [31:0] y1, y2, y3, y4    // 4 output neuron
);
    wire signed [31:0] temp[3:0];
    assign temp[0] = x1 * w11 + x2 * w12 + b1; 
    assign temp[1] = x1 * w21 + x2 * w22 + b2;
    assign temp[2] = x1 * w31 + x2 * w32 + b3; 
    assign temp[3] = x1 * w41 + x2 * w42 + b4;
    assign y1 = (temp[0] > 0) ? temp[0] : 0;
    assign y2 = (temp[1] > 0) ? temp[1] : 0;
    assign y3 = (temp[2] > 0) ? temp[2] : 0;
    assign y4 = (temp[3] > 0) ? temp[3] : 0;
endmodule
