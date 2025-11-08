`timescale 1ns/1ps

// =======================================================
// 1) Single Neuron Serial MAC + optional ReLU (parameterized)
//    - 64-bit accumulator to avoid overflow
// =======================================================
module serial_neuron_relu #(
    parameter W = 32,
    parameter USE_RELU = 1
)(
    input  wire                 clk,
    input  wire                 rst,
    input  wire                 start,
    input  wire [2:0]           num_inputs,   // up to 7 inputs (enough for our layers)
    input  wire signed [W-1:0]  bias_in,
    input  wire                 xw_valid,
    input  wire signed [W-1:0]  x_in,
    input  wire signed [W-1:0]  w_in,
    output reg                  busy,
    output reg                  done,
    output reg  signed [W-1:0]  y_out
);
    localparam WP = 2*W;

    reg  signed [WP-1:0] acc;
    reg  [2:0]           cnt;
    wire signed [WP-1:0] prod = $signed(x_in) * $signed(w_in);

    localparam S_IDLE=2'd0, S_RUN=2'd1, S_DONE=2'd2;
    reg [1:0] st;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            st    <= S_IDLE;
            acc   <= 0;
            cnt   <= 0;
            busy  <= 0;
            done  <= 0;
            y_out <= 0;
        end else begin
            done <= 0;
            case (st)
                S_IDLE: begin
                    if (start) begin
                        acc   <= $signed(bias_in);
                        cnt   <= 0;
                        busy  <= 1;
                        st    <= S_RUN;
                    end
                end
                S_RUN: begin
                    if (xw_valid) begin
                        acc <= acc + prod;
                        cnt <= cnt + 1;
                        if (cnt + 1 == num_inputs) begin
                            if (USE_RELU) begin
                                if (acc + prod > 0)
                                    y_out <= (acc + prod);  // otomatis truncated ke W bit
                                else
                                    y_out <= 0;
                            end else begin
                                y_out <= (acc + prod);      // otomatis truncated ke W bit
                            end
                            st <= S_DONE;
                        end
                    end
                end
                S_DONE: begin
                    busy <= 0;
                    done <= 1;
                    st   <= S_IDLE;
                end
            endcase
        end
    end
endmodule

// 2) FSM top-level – uses your full 8-layer weights/biases
//    Topology:
//      L1: 4 neurons, 4 inputs
//      L2: 2 neurons, 4 inputs
//      L3: 1 neuron , 2 inputs
//      L4: 1 neuron , 1 input
//      L5: 1 neuron , 1 input
//      L6: 2 neurons, 1 input each (same x, different w/b)
//      L7: 4 neurons, 2 inputs
//      L8: 4 neurons, 4 inputs
module top_level_fsm (
    input  wire clk,
    input  wire rst,
    input  wire start,
    input  wire signed [31:0] x1, x2, x3, x4,
    output reg done,
    output reg signed [31:0] y1, y2, y3, y4
);
    // memories per layer
    reg signed [31:0] X [0:3];
    reg signed [31:0] L1[0:3];
    reg signed [31:0] L2[0:1];
    reg signed [31:0] L3;
    reg signed [31:0] L4;
    reg signed [31:0] L5;
    reg signed [31:0] L6[0:1];
    reg signed [31:0] L7[0:3];
    reg signed [31:0] L8[0:3];

    // neuron instance (named param override to avoid Icarus hiccups)
    reg n_start, n_xw_valid;
    reg [2:0] n_num_inputs;
    reg signed [31:0] n_x, n_w, n_bias;
    wire n_busy, n_done;
    wire signed [31:0] n_y;

    serial_neuron_relu #(.W(32), .USE_RELU(1)) neuron (
        .clk(clk), .rst(rst),
        .start(n_start),
        .num_inputs(n_num_inputs),
        .bias_in(n_bias),
        .xw_valid(n_xw_valid),
        .x_in(n_x), .w_in(n_w),
        .busy(n_busy), .done(n_done), .y_out(n_y)
    );

    // Weights/Biases (from your reference "top_level")
    // L1 (4x4 + 4b)
    reg signed [31:0] W1[0:3][0:3], B1[0:3];
    // L2 (2x4 + 2b)
    reg signed [31:0] W2[0:1][0:3], B2[0:1];
    // L3 (1x2 + 1b)
    reg signed [31:0] W3[0:1], B3;
    // L4 (1x1 + 1b)
    reg signed [31:0] W4, B4;
    // L5 (1x1 + 1b)
    reg signed [31:0] W5, B5;
    // L6 (2x1 + 2b)
    reg signed [31:0] W6[0:1], B6[0:1];
    // L7 (4x2 + 4b)
    reg signed [31:0] W7[0:3][0:1], B7[0:3];
    // L8 (4x4 + 4b)
    reg signed [31:0] W8[0:3][0:3], B8[0:3];

    // FSM control
    localparam S_IDLE=0, S_INIT=1,
               S_L1_START=2, S_L1_FEED=3, S_L1_WAIT=4,
               S_L2_START=5, S_L2_FEED=6, S_L2_WAIT=7,
               S_L3_START=8, S_L3_FEED=9, S_L3_WAIT=10,
               S_L4_START=11, S_L4_FEED=12, S_L4_WAIT=13,
               S_L5_START=14, S_L5_FEED=15, S_L5_WAIT=16,
               S_L6_START=17, S_L6_FEED=18, S_L6_WAIT=19,
               S_L7_START=20, S_L7_FEED=21, S_L7_WAIT=22,
               S_L8_START=23, S_L8_FEED=24, S_L8_WAIT=25,
               S_COPY=26, S_DONE=27;
    reg [5:0] st;

    reg [2:0] idx_neu;  // neuron index within a layer
    reg [2:0] idx_in;   // input index within a neuron

    // helper: pulsing control
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            st        <= S_IDLE;
            done      <= 1'b0;
            y1 <= 0; y2 <= 0; y3 <= 0; y4 <= 0;
            n_start   <= 1'b0;
            n_xw_valid<= 1'b0;
            idx_neu   <= 3'd0;
            idx_in    <= 3'd0;
        end else begin
            n_start    <= 1'b0;  // default: 1-cycle pulses
            n_xw_valid <= 1'b0;
            done       <= 1'b0;

            case (st)
                // ----------------------------------------
                S_IDLE: begin
                    if (start) st <= S_INIT;
                end
                // ----------------------------------------
                S_INIT: begin
                    // inputs
                    X[0]=x1; X[1]=x2; X[2]=x3; X[3]=x4;

                    // L1
                    W1[0][0]= 32'sd6;  W1[0][1]= 32'sd21; W1[0][2]= 32'sd3;  W1[0][3]= 32'sd18; B1[0]= 32'sd1;
                    W1[1][0]=-32'sd3;  W1[1][1]= 32'sd16; W1[1][2]=-32'sd3;  W1[1][3]= 32'sd12; B1[1]= 32'sd0;
                    W1[2][0]= 32'sd5;  W1[2][1]=-32'sd6;  W1[2][2]=-32'sd15; W1[2][3]=-32'sd4;  B1[2]= 32'sd2;
                    W1[3][0]=-32'sd16; W1[3][1]=-32'sd9;  W1[3][2]=-32'sd17; W1[3][3]=-32'sd8;  B1[3]=-32'sd1;

                    // L2
                    W2[0][0]= 32'sd4;  W2[0][1]= 32'sd14; W2[0][2]= 32'sd8;  W2[0][3]= 32'sd15; B2[0]= 32'sd1;
                    W2[1][0]=-32'sd14; W2[1][1]= 32'sd14; W2[1][2]= 32'sd9;  W2[1][3]= 32'sd15; B2[1]= 32'sd4;

                    // L3
                    W3[0]=32'sd14; W3[1]=32'sd6; B3=32'sd5;

                    // L4
                    W4=32'sd7;  B4=32'sd10;

                    // L5
                    W5=32'sd1;  B5=-32'sd4;

                    // L6
                    W6[0]=-32'sd8; W6[1]= 32'sd14;  B6[0]=32'sd20; B6[1]=32'sd0;

                    // L7
                    W7[0][0]= 32'sd4;  W7[0][1]=-32'sd14; B7[0]=32'sd5;
                    W7[1][0]= 32'sd14; W7[1][1]= 32'sd14; B7[1]=32'sd3;
                    W7[2][0]= 32'sd8;  W7[2][1]= 32'sd9;  B7[2]=32'sd1;
                    W7[3][0]= 32'sd15; W7[3][1]= 32'sd15; B7[3]=32'sd2;

                    // L8
                    W8[0][0]= 32'sd11; W8[0][1]=-32'sd7;  W8[0][2]= 32'sd10; W8[0][3]=-32'sd7;  B8[0]=-32'sd10;
                    W8[1][0]= 32'sd9;  W8[1][1]=-32'sd6;  W8[1][2]= 32'sd11; W8[1][3]=-32'sd7;  B8[1]= 32'sd10;
                    W8[2][0]= 32'sd10; W8[2][1]=-32'sd15; W8[2][2]=-32'sd5;  W8[2][3]= 32'sd7;  B8[2]= 32'sd10;
                    W8[3][0]= 32'sd1;  W8[3][1]= 32'sd17; W8[3][2]= 32'sd4;  W8[3][3]= 32'sd12; B8[3]=-32'sd10;

                    idx_neu <= 0;
                    idx_in  <= 0;
                    st      <= S_L1_START;
                end

                // --------------- L1 (4 neurons, 4 inputs) ----------------
                S_L1_START: begin
                    if (!n_busy) begin
                        n_start      <= 1'b1;
                        n_num_inputs <= 3'd4;
                        n_bias       <= B1[idx_neu];
                        idx_in       <= 0;
                        st           <= S_L1_FEED;
                    end
                end
                S_L1_FEED: begin
                    if (n_busy && idx_in < 4) begin
                        n_x        <= X[idx_in];
                        n_w        <= W1[idx_neu][idx_in];
                        n_xw_valid <= 1'b1;
                        idx_in     <= idx_in + 1;
                    end else if (idx_in == 4) begin
                        st <= S_L1_WAIT;
                    end
                end
                S_L1_WAIT: begin
                    if (n_done) begin
                        L1[idx_neu] <= n_y;
                        idx_in <= 0;
                        if (idx_neu == 3) begin
                            idx_neu <= 0;
                            st      <= S_L2_START;
                        end else begin
                            idx_neu <= idx_neu + 1;
                            st      <= S_L1_START;
                        end
                    end
                end

                // --------------- L2 (2 neurons, 4 inputs) ----------------
                S_L2_START: begin
                    if (!n_busy) begin
                        n_start      <= 1'b1;
                        n_num_inputs <= 3'd4;
                        n_bias       <= B2[idx_neu];
                        idx_in       <= 0;
                        st           <= S_L2_FEED;
                    end
                end
                S_L2_FEED: begin
                    if (n_busy && idx_in < 4) begin
                        n_x        <= L1[idx_in];
                        n_w        <= W2[idx_neu][idx_in];
                        n_xw_valid <= 1'b1;
                        idx_in     <= idx_in + 1;
                    end else if (idx_in == 4) begin
                        st <= S_L2_WAIT;
                    end
                end
                S_L2_WAIT: begin
                    if (n_done) begin
                        L2[idx_neu] <= n_y;
                        idx_in <= 0;
                        if (idx_neu == 1) begin
                            idx_neu <= 0;
                            st      <= S_L3_START;
                        end else begin
                            idx_neu <= idx_neu + 1;
                            st      <= S_L2_START;
                        end
                    end
                end

                // --------------- L3 (1 neuron, 2 inputs) -----------------
                S_L3_START: begin
                    if (!n_busy) begin
                        n_start      <= 1'b1;
                        n_num_inputs <= 3'd2;
                        n_bias       <= B3;
                        idx_in       <= 0;
                        st           <= S_L3_FEED;
                    end
                end
                S_L3_FEED: begin
                    if (n_busy && idx_in < 2) begin
                        n_x        <= L2[idx_in];
                        n_w        <= W3[idx_in];
                        n_xw_valid <= 1'b1;
                        idx_in     <= idx_in + 1;
                    end else if (idx_in == 2) begin
                        st <= S_L3_WAIT;
                    end
                end
                S_L3_WAIT: begin
                    if (n_done) begin
                        L3     <= n_y;
                        idx_in <= 0;
                        st     <= S_L4_START;
                    end
                end

                // --------------- L4 (1 neuron, 1 input) ------------------
                S_L4_START: begin
                    if (!n_busy) begin
                        n_start      <= 1'b1;
                        n_num_inputs <= 3'd1;
                        n_bias       <= B4;
                        idx_in       <= 0;
                        st           <= S_L4_FEED;
                    end
                end
                S_L4_FEED: begin
                    if (n_busy && idx_in < 1) begin
                        n_x        <= L3;
                        n_w        <= W4;
                        n_xw_valid <= 1'b1;
                        idx_in     <= idx_in + 1;
                    end else if (idx_in == 1) begin
                        st <= S_L4_WAIT;
                    end
                end
                S_L4_WAIT: begin
                    if (n_done) begin
                        L4     <= n_y;
                        idx_in <= 0;
                        st     <= S_L5_START;
                    end
                end

                // --------------- L5 (1 neuron, 1 input) ------------------
                S_L5_START: begin
                    if (!n_busy) begin
                        n_start      <= 1'b1;
                        n_num_inputs <= 3'd1;
                        n_bias       <= B5;
                        idx_in       <= 0;
                        st           <= S_L5_FEED;
                    end
                end
                S_L5_FEED: begin
                    if (n_busy && idx_in < 1) begin
                        n_x        <= L4;
                        n_w        <= W5;
                        n_xw_valid <= 1'b1;
                        idx_in     <= idx_in + 1;
                    end else if (idx_in == 1) begin
                        st <= S_L5_WAIT;
                    end
                end
                S_L5_WAIT: begin
                    if (n_done) begin
                        L5     <= n_y;
                        idx_in <= 0;
                        st     <= S_L6_START;
                    end
                end

                // --------------- L6 (2 neurons, 1 input each) ------------
                S_L6_START: begin
                    if (!n_busy) begin
                        n_start      <= 1'b1;
                        n_num_inputs <= 3'd1;
                        n_bias       <= B6[idx_neu];
                        idx_in       <= 0;
                        st           <= S_L6_FEED;
                    end
                end
                S_L6_FEED: begin
                    if (n_busy && idx_in < 1) begin
                        n_x        <= L5;           // same input to both neurons
                        n_w        <= W6[idx_neu];  // their respective weight
                        n_xw_valid <= 1'b1;
                        idx_in     <= idx_in + 1;
                    end else if (idx_in == 1) begin
                        st <= S_L6_WAIT;
                    end
                end
                S_L6_WAIT: begin
                    if (n_done) begin
                        L6[idx_neu] <= n_y;
                        idx_in <= 0;
                        if (idx_neu == 1) begin
                            idx_neu <= 0;
                            st      <= S_L7_START;
                        end else begin
                            idx_neu <= idx_neu + 1;
                            st      <= S_L6_START;
                        end
                    end
                end

                // --------------- L7 (4 neurons, 2 inputs) ----------------
                S_L7_START: begin
                    if (!n_busy) begin
                        n_start      <= 1'b1;
                        n_num_inputs <= 3'd2;
                        n_bias       <= B7[idx_neu];
                        idx_in       <= 0;
                        st           <= S_L7_FEED;
                    end
                end
                S_L7_FEED: begin
                    if (n_busy && idx_in < 2) begin
                        n_x        <= L6[idx_in];
                        n_w        <= W7[idx_neu][idx_in];
                        n_xw_valid <= 1'b1;
                        idx_in     <= idx_in + 1;
                    end else if (idx_in == 2) begin
                        st <= S_L7_WAIT;
                    end
                end
                S_L7_WAIT: begin
                    if (n_done) begin
                        L7[idx_neu] <= n_y;
                        idx_in <= 0;
                        if (idx_neu == 3) begin
                            idx_neu <= 0;
                            st      <= S_L8_START;
                        end else begin
                            idx_neu <= idx_neu + 1;
                            st      <= S_L7_START;
                        end
                    end
                end

                // --------------- L8 (4 neurons, 4 inputs) ----------------
                S_L8_START: begin
                    if (!n_busy) begin
                        n_start      <= 1'b1;
                        n_num_inputs <= 3'd4;
                        n_bias       <= B8[idx_neu];
                        idx_in       <= 0;
                        st           <= S_L8_FEED;
                    end
                end
                S_L8_FEED: begin
                    if (n_busy && idx_in < 4) begin
                        n_x        <= L7[idx_in];
                        n_w        <= W8[idx_neu][idx_in];
                        n_xw_valid <= 1'b1;
                        idx_in     <= idx_in + 1;
                    end else if (idx_in == 4) begin
                        st <= S_L8_WAIT;
                    end
                end
                S_L8_WAIT: begin
                    if (n_done) begin
                        L8[idx_neu] <= n_y;
                        idx_in <= 0;
                        if (idx_neu == 3) begin
                            idx_neu <= 0;
                            st      <= S_COPY;
                        end else begin
                            idx_neu <= idx_neu + 1;
                            st      <= S_L8_START;
                        end
                    end
                end

                // ----------------------------------------
                S_COPY: begin
                    y1 <= L8[0];
                    y2 <= L8[1];
                    y3 <= L8[2];
                    y4 <= L8[3];
                    st <= S_DONE;
                end

                S_DONE: begin
                    done <= 1'b1;
                end
                // ----------------------------------------
                default: st <= S_IDLE;
            endcase
        end
    end
endmodule


// 3) Testbench

module tb_top_level_fsm;
    reg clk, rst, start;
    reg signed [31:0] x1, x2, x3, x4;
    wire done;
    wire signed [31:0] y1, y2, y3, y4;

    top_level_fsm dut (
        .clk(clk), .rst(rst), .start(start),
        .x1(x1), .x2(x2), .x3(x3), .x4(x4),
        .done(done),
        .y1(y1), .y2(y2), .y3(y3), .y4(y4)
    );

    initial begin clk=0; forever #5 clk=~clk; end

    initial begin
        $dumpfile("fsm_nn.vcd");
        $dumpvars(0, tb_top_level_fsm);
        rst=1; start=0;
        x1=32'sd0; x2=32'sd1; x3=32'sd1; x4=32'sd0;
        #20; rst=0; #20;
        start=1; #10; start=0;
        wait(done);
        #20;
        $display("=== DONE ===");
        $display("Y = %0d %0d %0d %0d", y1,y2,y3,y4);
        $finish;
    end
endmodule
