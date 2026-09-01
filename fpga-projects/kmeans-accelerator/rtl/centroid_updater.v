// centroid_updater.v
// Person C's original stage - K=4 hardcoded (matches project spec).
//
// Two jobs:
// 1. ACCUMULATE: every cycle 'accumulate' pulses with a valid cluster_id and
//    pixel R/G/B, add that pixel into the matching cluster's running sum.
// 2. UPDATE: when 'update' pulses (all pixels for this pass done), divide
//    each cluster's sums by its pixel count to get the new centroid.
//    If a cluster got zero pixels this pass, keep its old centroid
//    (avoids divide-by-zero).
//
// Division uses the '/' operator - Vivado infers a divider core for this.
// Fine for K=4 at this scale; documented here since it's a real hardware
// cost (more LUTs/DSPs than a shift-based average would use).

module centroid_updater #(
    parameter ACC_WIDTH = 16,
    parameter CNT_WIDTH = 5
) (
    input clk,
    input rst,

    // accumulate interface
    input                   accumulate,
    input  [1:0]            cluster_id,
    input  [7:0]            pr, pg, pb,

    // reset accumulators at the start of each pass
    input                   reset_acc,

    // update / divide interface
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

    integer i;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < 4; i = i + 1) begin
                sum_r[i] <= 0; sum_g[i] <= 0; sum_b[i] <= 0; count[i] <= 0;
            end
            done <= 0;
        end else begin
            done <= 0;

            if (reset_acc) begin
                for (i = 0; i < 4; i = i + 1) begin
                    sum_r[i] <= 0; sum_g[i] <= 0; sum_b[i] <= 0; count[i] <= 0;
                end
            end else if (accumulate) begin
                sum_r[cluster_id] <= sum_r[cluster_id] + pr;
                sum_g[cluster_id] <= sum_g[cluster_id] + pg;
                sum_b[cluster_id] <= sum_b[cluster_id] + pb;
                count[cluster_id] <= count[cluster_id] + 1'b1;
            end else if (update) begin
                new_c0r <= (count[0] == 0) ? old_c0r : (sum_r[0] / count[0]);
                new_c0g <= (count[0] == 0) ? old_c0g : (sum_g[0] / count[0]);
                new_c0b <= (count[0] == 0) ? old_c0b : (sum_b[0] / count[0]);

                new_c1r <= (count[1] == 0) ? old_c1r : (sum_r[1] / count[1]);
                new_c1g <= (count[1] == 0) ? old_c1g : (sum_g[1] / count[1]);
                new_c1b <= (count[1] == 0) ? old_c1b : (sum_b[1] / count[1]);

                new_c2r <= (count[2] == 0) ? old_c2r : (sum_r[2] / count[2]);
                new_c2g <= (count[2] == 0) ? old_c2g : (sum_g[2] / count[2]);
                new_c2b <= (count[2] == 0) ? old_c2b : (sum_b[2] / count[2]);

                new_c3r <= (count[3] == 0) ? old_c3r : (sum_r[3] / count[3]);
                new_c3g <= (count[3] == 0) ? old_c3g : (sum_g[3] / count[3]);
                new_c3b <= (count[3] == 0) ? old_c3b : (sum_b[3] / count[3]);

                done <= 1;
            end
        end
    end

endmodule
