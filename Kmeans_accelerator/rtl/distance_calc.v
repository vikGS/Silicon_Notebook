// distance_calc.v
// K=4 parallel distance units, one per centroid, all computing simultaneously
// against the same input pixel. This parallelism is the whole point of doing
// this in hardware instead of software.

module distance_calc #(
    parameter DIST_WIDTH = 12
) (
    input  [7:0] pr, pg, pb,               // current pixel
    input  [7:0] c0r, c0g, c0b,            // centroid 0
    input  [7:0] c1r, c1g, c1b,            // centroid 1
    input  [7:0] c2r, c2g, c2b,            // centroid 2
    input  [7:0] c3r, c3g, c3b,            // centroid 3
    output [DIST_WIDTH-1:0] dist0, dist1, dist2, dist3
);

    manhattan_dist #(.DIST_WIDTH(DIST_WIDTH)) u0 (
        .pr(pr), .pg(pg), .pb(pb), .cr(c0r), .cg(c0g), .cb(c0b), .dist(dist0));

    manhattan_dist #(.DIST_WIDTH(DIST_WIDTH)) u1 (
        .pr(pr), .pg(pg), .pb(pb), .cr(c1r), .cg(c1g), .cb(c1b), .dist(dist1));

    manhattan_dist #(.DIST_WIDTH(DIST_WIDTH)) u2 (
        .pr(pr), .pg(pg), .pb(pb), .cr(c2r), .cg(c2g), .cb(c2b), .dist(dist2));

    manhattan_dist #(.DIST_WIDTH(DIST_WIDTH)) u3 (
        .pr(pr), .pg(pg), .pb(pb), .cr(c3r), .cg(c3g), .cb(c3b), .dist(dist3));

endmodule
