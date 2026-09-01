// min_finder.v
// Person B - Classification Stage
// Takes K=4 Manhattan distances in, outputs the index (cluster ID) of the
// smallest one. Simple pairwise tournament comparator tree.
// Fully combinational - no clock needed.

module min_finder #(
    parameter DIST_WIDTH = 12   // must be wide enough for max possible distance sum
) (
    input  [DIST_WIDTH-1:0] dist0,
    input  [DIST_WIDTH-1:0] dist1,
    input  [DIST_WIDTH-1:0] dist2,
    input  [DIST_WIDTH-1:0] dist3,
    output [1:0]             cluster_id   // 0-3, index of the minimum distance
);

    // Round 1: compare pairs
    wire pair0_sel;                 // 0 -> dist0 smaller, 1 -> dist1 smaller
    wire pair1_sel;                 // 0 -> dist2 smaller, 1 -> dist3 smaller
    wire [DIST_WIDTH-1:0] pair0_min;
    wire [DIST_WIDTH-1:0] pair1_min;

    assign pair0_sel = (dist1 < dist0);
    assign pair0_min = pair0_sel ? dist1 : dist0;

    assign pair1_sel = (dist3 < dist2);
    assign pair1_min = pair1_sel ? dist3 : dist2;

    // Round 2: compare winners of each pair
    wire final_sel;                 // 0 -> pair0 winner smaller, 1 -> pair1 winner smaller
    assign final_sel = (pair1_min < pair0_min);

    // Reconstruct final index: 2 bits = {which pair, which of the pair}
    assign cluster_id = final_sel ? {1'b1, pair1_sel} : {1'b0, pair0_sel};

endmodule
