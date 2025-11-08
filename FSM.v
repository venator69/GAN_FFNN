`timescale 1ns/1ps

// =======================================================
// 1) Neuron tunggal berseri (serial MAC + ReLU)
// =======================================================
module serial_neuron_relu #(
    parameter W = 32
)(
    input  wire                 clk,
    input  wire                 rst,
    input  wire                 start,
    input  wire [1:0]           num_inputs,   // jumlah input (0..3)
    input  wire signed [W-1:0]  bias_in,

    // pasangan input (x,w)
    input  wire                 xw_valid,
    input  wire signed [W-1:0]  x_in,
    input  wire signed [W-1:0]  w_in,

    output reg                  busy,
    output reg                  done,
    output reg  signed [W-1:0]  y_out
);
    reg signed [W-1:0] acc;
    reg [1:0]          cnt;
    wire signed [W-1:0] prod = x_in * w_in;

    localparam S_IDLE=2'd0, S_RUN=2'd1, S_DONE=2'd2;
    reg [1:0] st;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            st   <= S_IDLE;
            acc  <= 0;
            cnt  <= 0;
            busy <= 0;
            done <= 0;
            y_out<= 0;
        end else begin
            done <= 0;
            case (st)
                S_IDLE: begin
                    busy <= 0;
                    if (start) begin
                        acc  <= bias_in;
                        cnt  <= 0;
                        busy <= 1;
                        st   <= S_RUN;
                    end
                end
                S_RUN: begin
                    if (xw_valid) begin
                        acc <= acc + prod;
                        if (cnt == num_inputs) begin
                            y_out <= ( (acc + prod) > 0 ) ? (acc + prod) : 0;
                            st    <= S_DONE;
                        end
                        cnt <= cnt + 1'b1;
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


// =======================================================
// 2) FSM Controller + Memory untuk 7 Layer Network
// =======================================================
module single_neuron_fsm_net (
    input  wire clk,
    input  wire rst,
    input  wire start,
    output reg done,
    output reg signed [31:0] y1, y2, y3, y4
);
    // --- Memory data (contoh nilai tetap) ---
    reg signed [31:0] X [0:3];  // input layer
    reg signed [31:0] W1 [0:3][0:3], B1 [0:3];
    reg signed [31:0] W2 [0:1][0:3], B2 [0:1];
    reg signed [31:0] W3 [0:1], B3;
    reg signed [31:0] W45, B45;
    reg signed [31:0] W6 [0:1], B6 [0:1];
    reg signed [31:0] W7 [0:3][0:1], B7 [0:3];

    // Output antar-layer
    reg signed [31:0] L1Y[0:3];
    reg signed [31:0] L2Y[0:1];
    reg signed [31:0] L3Y, L45Y;
    reg signed [31:0] L6Y[0:1];
    reg signed [31:0] L7Y[0:3];

    // --- Neuron Instance ---
    reg n_start, n_xw_valid;
    reg [1:0] n_num_inputs;
    reg signed [31:0] n_x, n_w, n_bias;
    wire n_busy, n_done;
    wire signed [31:0] n_y;

    serial_neuron_relu u_neuron(
        .clk(clk), .rst(rst), .start(n_start),
        .num_inputs(n_num_inputs), .bias_in(n_bias),
        .xw_valid(n_xw_valid),
        .x_in(n_x), .w_in(n_w),
        .busy(n_busy), .done(n_done), .y_out(n_y)
    );

    // --- FSM State ---
    localparam S_IDLE=0, S_INIT=1, S_L1=2, S_L2=3, S_L3=4, S_L45=5, S_L6=6, S_L7=7, S_DONE=8;
    reg [3:0] st;
    reg [1:0] idx_neu, idx_in;

    task start_neuron;
        input [1:0] nin;
        input signed [31:0] b;
        begin
            n_num_inputs <= nin;
            n_bias <= b;
            n_start <= 1;
        end
    endtask

    task feed_xw;
        input signed [31:0] xv, wv;
        begin
            n_x <= xv; n_w <= wv; n_xw_valid <= 1;
        end
    endtask

    integer i,j;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            st <= S_IDLE;
            n_start <= 0; n_xw_valid <= 0;
            idx_neu <= 0; idx_in <= 0;
            done <= 0;
            y1<=0; y2<=0; y3<=0; y4<=0;
        end else begin
            n_start <= 0; n_xw_valid <= 0; done <= 0;
            case (st)
                S_IDLE: if (start) st <= S_INIT;

                // -----------------------------
                S_INIT: begin
                    // isi data contoh tetap
                    X[0]=3; X[1]=-1; X[2]=2; X[3]=0;
                    // Layer1
                    W1[0][0]=2; W1[0][1]=1; W1[0][2]=-1; W1[0][3]=0; B1[0]=1;
                    W1[1][0]=-2;W1[1][1]=3; W1[1][2]=0;  W1[1][3]=1; B1[1]=0;
                    W1[2][0]=1; W1[2][1]=1; W1[2][2]=1;  W1[2][3]=1; B1[2]=-2;
                    W1[3][0]=0; W1[3][1]=-1;W1[3][2]=2;  W1[3][3]=2; B1[3]=1;
                    // Layer2
                    W2[0][0]=1; W2[0][1]=0; W2[0][2]=1; W2[0][3]=-1; B2[0]=2;
                    W2[1][0]=-1;W2[1][1]=2; W2[1][2]=0; W2[1][3]=1;  B2[1]=-1;
                    // Layer3
                    W3[0]=2; W3[1]=-1; B3=0;
                    // Layer4to5
                    W45=1; B45=1;
                    // Layer6
                    W6[0]=1; W6[1]=-1; B6[0]=0; B6[1]=2;
                    // Layer7
                    W7[0][0]=1; W7[0][1]=1; B7[0]=0;
                    W7[1][0]=1; W7[1][1]=-1;B7[1]=1;
                    W7[2][0]=-1;W7[2][1]=1; B7[2]=0;
                    W7[3][0]=2; W7[3][1]=0; B7[3]=-1;

                    idx_neu<=0; idx_in<=0;
                    st<=S_L1;
                end

                // -----------------------------
                // Layer 1
                S_L1: begin
                    if (!n_busy && !n_done && idx_in==0)
                        start_neuron(2'd3,B1[idx_neu]);
                    if ((n_busy||n_start)&&(idx_in<4)) begin
                        feed_xw(X[idx_in],W1[idx_neu][idx_in]);
                        idx_in<=idx_in+1;
                    end
                    if (n_done) begin
                        L1Y[idx_neu]<=n_y;
                        idx_in<=0;
                        if (idx_neu==3) begin idx_neu<=0; st<=S_L2; end
                        else idx_neu<=idx_neu+1;
                    end
                end

                // -----------------------------
                // Layer 2
                S_L2: begin
                    if (!n_busy && !n_done && idx_in==0)
                        start_neuron(2'd3,B2[idx_neu]);
                    if ((n_busy||n_start)&&(idx_in<4)) begin
                        feed_xw(L1Y[idx_in],W2[idx_neu][idx_in]);
                        idx_in<=idx_in+1;
                    end
                    if (n_done) begin
                        L2Y[idx_neu]<=n_y;
                        idx_in<=0;
                        if (idx_neu==1) begin idx_neu<=0; st<=S_L3; end
                        else idx_neu<=idx_neu+1;
                    end
                end

                // -----------------------------
                // Layer 3
                S_L3: begin
                    if (!n_busy&&!n_done&&idx_in==0)
                        start_neuron(2'd1,B3);
                    if ((n_busy||n_start)&&(idx_in<2)) begin
                        feed_xw(L2Y[idx_in],W3[idx_in]);
                        idx_in<=idx_in+1;
                    end
                    if (n_done) begin
                        L3Y<=n_y; idx_in<=0; st<=S_L45;
                    end
                end

                // -----------------------------
                // Layer 4-5
                S_L45: begin
                    if (!n_busy&&!n_done&&idx_in==0)
                        start_neuron(2'd0,B45);
                    if ((n_busy||n_start)&&(idx_in<1)) begin
                        feed_xw(L3Y,W45); idx_in<=idx_in+1;
                    end
                    if (n_done) begin
                        L45Y<=n_y; idx_in<=0; st<=S_L6;
                    end
                end

                // -----------------------------
                // Layer 6
                S_L6: begin
                    if (!n_busy&&!n_done&&idx_in==0)
                        start_neuron(2'd0,B6[idx_neu]);
                    if ((n_busy||n_start)&&(idx_in<1)) begin
                        feed_xw(L45Y,W6[idx_neu]); idx_in<=idx_in+1;
                    end
                    if (n_done) begin
                        L6Y[idx_neu]<=n_y; idx_in<=0;
                        if (idx_neu==1) begin idx_neu<=0; st<=S_L7; end
                        else idx_neu<=idx_neu+1;
                    end
                end

                // -----------------------------
                // Layer 7
                S_L7: begin
                    if (!n_busy&&!n_done&&idx_in==0)
                        start_neuron(2'd1,B7[idx_neu]);
                    if ((n_busy||n_start)&&(idx_in<2)) begin
                        feed_xw(L6Y[idx_in],W7[idx_neu][idx_in]);
                        idx_in<=idx_in+1;
                    end
                    if (n_done) begin
                        L7Y[idx_neu]<=n_y; idx_in<=0;
                        if (idx_neu==3) begin
                            y1<=L7Y[0]; y2<=L7Y[1]; y3<=L7Y[2]; y4<=L7Y[3];
                            st<=S_DONE;
                        end else idx_neu<=idx_neu+1;
                    end
                end

                // -----------------------------
                S_DONE: done<=1;
            endcase
        end
    end
endmodule

