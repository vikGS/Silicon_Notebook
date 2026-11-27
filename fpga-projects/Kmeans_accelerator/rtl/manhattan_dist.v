// manhattan_dist.v
// One distance unit: |Rp-Rc| + |Gp-Gc| + |Bp-Bc|. Fully combinational.
// distance_calc.v instantiates 4 of these in parallel (one per centroid).

module manhattan_dist #(
    parameter DIST_WIDTH = 12
) (
    input  [7:0] pr, pg, pb,   // pixel R,G,B
    input  [7:0] cr, cg, cb,   // centroid R,G,B
    output [DIST_WIDTH-1:0] dist
);
    wire [7:0] dr = (pr > cr) ? (pr - cr) : (cr - pr);
    wire [7:0] dg = (pg > cg) ? (pg - cg) : (cg - pg);
    wire [7:0] db = (pb > cb) ? (pb - cb) : (cb - pb);

    assign dist = dr + dg + db;
endmodule
