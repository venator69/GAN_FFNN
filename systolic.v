`timescale 1ns/1ps

// Processing Element
module PE(
    input  wire clk,
    input  wire rst,
    input  wire signed [31:0] inX,
    input  wire signed [31:0] inW,
    input  wire signed [31:0] inSum,
    output reg  signed [31:0] outX,
    output reg  signed [31:0] outW,
    output reg  signed [31:0] outSum
);
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            outX   <= 0;
            outW   <= 0;
            outSum <= 0;
        end else begin
            outSum <= inSum + (inX * inW);
            outX   <= inX;
            outW   <= inW;
        end
    end
endmodule


// -----------------------------
// Systolic Array 4x4
// -----------------------------
`timescale 1ns/1ps

module systolic(
    input  wire clk,
    input  wire rst,
    input  wire signed [31:0] x1, x2, x3, x4,
    input  wire signed [31:0] b1, b2, b3, b4,
    input  wire signed [31:0] w11, w12, w13, w14,
    input  wire signed [31:0] w21, w22, w23, w24,
    input  wire signed [31:0] w31, w32, w33, w34,
    input  wire signed [31:0] w41, w42, w43, w44,
    output wire signed [31:0] y1, y2, y3, y4
);
    // Input vector + bias term
    wire signed [31:0] x_vec [0:4];
    assign x_vec[0] = x1;
    assign x_vec[1] = x2;
    assign x_vec[2] = x3;
    assign x_vec[3] = x4;
    assign x_vec[4] = 32'sd1;  // bias constant

    // Weight matrix (last column = bias)
    wire signed [31:0] W [0:3][0:4];
    assign W[0][0]=w11; assign W[0][1]=w12; assign W[0][2]=w13; assign W[0][3]=w14; assign W[0][4]=b1;
    assign W[1][0]=w21; assign W[1][1]=w22; assign W[1][2]=w23; assign W[1][3]=w24; assign W[1][4]=b2;
    assign W[2][0]=w31; assign W[2][1]=w32; assign W[2][2]=w33; assign W[2][3]=w34; assign W[2][4]=b3;
    assign W[3][0]=w41; assign W[3][1]=w42; assign W[3][2]=w43; assign W[3][3]=w44; assign W[3][4]=b4;

    // Internal pipelines
    wire signed [31:0] x_pipe [0:3][0:4];
    wire signed [31:0] sum_pipe [0:3][0:4];

    genvar r, c;
    // Generate processing element
    generate
        for (r = 0; r < 4; r = r + 1) begin: ROW
            for (c = 0; c < 5; c = c + 1) begin: COL
                wire signed [31:0] inX;
                wire signed [31:0] inW;
                wire signed [31:0] inSum;

                if (r == 0 && c == 0) begin
                    assign inX   = x_vec[0];
                    assign inW   = W[r][0];
                    assign inSum = 32'sd0;
                end else if (r == 0 && c > 0) begin
                    assign inX   = x_vec[c];
                    assign inW   = W[r][c];
                    assign inSum = sum_pipe[r][c-1];
                end else if (r > 0 && c == 0) begin
                    assign inX   = x_pipe[r-1][c];
                    assign inW   = W[r][0];
                    assign inSum = 32'sd0;
                end else begin
                    assign inX   = x_pipe[r-1][c];
                    assign inW   = W[r][c];
                    assign inSum = sum_pipe[r][c-1];
                end

                PE pe32 (
                    .clk(clk),
                    .rst(rst),
                    .inX(inX),
                    .inW(inW),
                    .inSum(inSum),
                    .outX(x_pipe[r][c]),
                    .outW(),
                    .outSum(sum_pipe[r][c])
                );
            end
        end
    endgenerate

    // Hasil akhir
    assign y1 = (sum_pipe[0][4] < 0) ? 0 : sum_pipe[0][4];
    assign y2 = (sum_pipe[1][4] < 0) ? 0 : sum_pipe[1][4];
    assign y3 = (sum_pipe[2][4] < 0) ? 0 : sum_pipe[2][4];
    assign y4 = (sum_pipe[3][4] < 0) ? 0 : sum_pipe[3][4];
endmodule
