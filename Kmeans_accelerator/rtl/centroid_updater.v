// centroid_updater.v
// SYNTHESIZABLE VERSION for Zybo/Vivado Implementation
// Replaced the non-synthesizable '/' operator with a multi-cycle serial divider.

module centroid_updater #(
    parameter ACC_WIDTH = 16,
    parameter CNT_WIDTH = 5
) (
    input clk,
    input rst,

    input                   accumulate,
    input  [1:0]            cluster_id,
    input  [7:0]            pr, pg, pb,
    input                   reset_acc,

    input                   update,
    input  [7:0]            old_c0r, old_c0g, old_c0b,
    input  [7:0]            old_c1r, old_c1g, old_c1b,
    input  [7:0]            old_c2r, old_c2g, old_c2b,
    input  [7:0]            old_c3r, old_c3g, old_c3b,

    output reg [7:0]        new_c0r, new_c0g, new_c0b,
    output reg [7:0]        new_c1r, new_c1g, new_c1b,
    output reg [7:0]        new_c2r, new_c2g, new_c2b,
    output reg [7:0]        new_c3r, new_c3g, new_c3b,
    output reg              done
);

    reg [ACC_WIDTH-1:0] sum_r [0:3];
    reg [ACC_WIDTH-1:0] sum_g [0:3];
    reg [ACC_WIDTH-1:0] sum_b [0:3];
    reg [CNT_WIDTH-1:0] count [0:3];

    // Wires for the hardware division results
    wire [7:0] q_r [0:3];
    wire [7:0] q_g [0:3];
    wire [7:0] q_b [0:3];
    wire div_done_all;

    integer i;

    // Accumulation Logic
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < 4; i = i + 1) begin
                sum_r[i] <= 0; sum_g[i] <= 0; sum_b[i] <= 0; count[i] <= 0;
            end
        end else if (reset_acc) begin
            for (i = 0; i < 4; i = i + 1) begin
                sum_r[i] <= 0; sum_g[i] <= 0; sum_b[i] <= 0; count[i] <= 0;
            end
        end else if (accumulate) begin
            sum_r[cluster_id] <= sum_r[cluster_id] + pr;
            sum_g[cluster_id] <= sum_g[cluster_id] + pg;
            sum_b[cluster_id] <= sum_b[cluster_id] + pb;
            count[cluster_id] <= count[cluster_id] + 1'b1;
        end
    end

    // 12 Parallel Serial Dividers for Centroid Calculation
    genvar k;
    generate
        for (k = 0; k < 4; k = k + 1) begin : div_gen
            serial_divider #(.W_N(ACC_WIDTH), .W_D(CNT_WIDTH)) div_r (
                .clk(clk), .rst(rst), .start(update), .N(sum_r[k]), .D(count[k]), .Q(q_r[k])
            );
            serial_divider #(.W_N(ACC_WIDTH), .W_D(CNT_WIDTH)) div_g (
                .clk(clk), .rst(rst), .start(update), .N(sum_g[k]), .D(count[k]), .Q(q_g[k])
            );
            serial_divider #(.W_N(ACC_WIDTH), .W_D(CNT_WIDTH)) div_b (
                .clk(clk), .rst(rst), .start(update), .N(sum_b[k]), .D(count[k]), .Q(q_b[k])
            );
        end
    endgenerate

    // Divider done signal generation (takes ACC_WIDTH cycles to complete)
    reg [4:0] div_timer;
    always @(posedge clk or posedge rst) begin
        if (rst) div_timer <= 0;
        else if (update) div_timer <= ACC_WIDTH + 2; 
        else if (div_timer > 0) div_timer <= div_timer - 1;
    end
    assign div_done_all = (div_timer == 1);

    // Update Logic: Latch divider outputs when done
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            new_c0r <= 0; new_c0g <= 0; new_c0b <= 0;
            new_c1r <= 0; new_c1g <= 0; new_c1b <= 0;
            new_c2r <= 0; new_c2g <= 0; new_c2b <= 0;
            new_c3r <= 0; new_c3g <= 0; new_c3b <= 0;
            done <= 0;
        end else begin
            done <= 0; // default state
            if (div_done_all) begin
                new_c0r <= (count[0] == 0) ? old_c0r : q_r[0];
                new_c0g <= (count[0] == 0) ? old_c0g : q_g[0];
                new_c0b <= (count[0] == 0) ? old_c0b : q_b[0];

                new_c1r <= (count[1] == 0) ? old_c1r : q_r[1];
                new_c1g <= (count[1] == 0) ? old_c1g : q_g[1];
                new_c1b <= (count[1] == 0) ? old_c1b : q_b[1];

                new_c2r <= (count[2] == 0) ? old_c2r : q_r[2];
                new_c2g <= (count[2] == 0) ? old_c2g : q_g[2];
                new_c2b <= (count[2] == 0) ? old_c2b : q_b[2];

                new_c3r <= (count[3] == 0) ? old_c3r : q_r[3];
                new_c3g <= (count[3] == 0) ? old_c3g : q_g[3];
                new_c3b <= (count[3] == 0) ? old_c3b : q_b[3];
                done <= 1;
            end
        end
    end
endmodule

// Helper Module: Synthesizable Multi-Cycle Restoring Divider
module serial_divider #(
    parameter W_N = 16, 
    parameter W_D = 5
) (
    input clk, input rst, input start,
    input [W_N-1:0] N, input [W_D-1:0] D,
    output [7:0] Q // Output is standard 8-bit RGB
);
    reg [W_N-1:0] quotient;
    reg [W_N+W_D-1:0] dividend_copy;
    reg [W_D-1:0] divisor_copy;
    reg [4:0] bits_left;

    assign Q = quotient[7:0]; // Truncate to 8-bit RGB output

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            quotient <= 0; dividend_copy <= 0; divisor_copy <= 0; bits_left <= 0;
        end else if (start && D != 0) begin
            quotient <= 0;
            dividend_copy <= { {W_D{1'b0}}, N };
            divisor_copy <= D;
            bits_left <= W_N;
        end else if (bits_left > 0) begin
            if (dividend_copy[W_N+W_D-2 : W_N-1] >= divisor_copy) begin
                dividend_copy <= { (dividend_copy[W_N+W_D-2 : W_N-1] - divisor_copy), dividend_copy[W_N-2:0], 1'b0 };
                quotient <= {quotient[W_N-2:0], 1'b1};
            end else begin
                dividend_copy <= { dividend_copy[W_N+W_D-2:0], 1'b0 };
                quotient <= {quotient[W_N-2:0], 1'b0};
            end
            bits_left <= bits_left - 1;
        end
    end
endmodule