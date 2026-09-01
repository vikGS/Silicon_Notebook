// kmeans_top.v
// Wires the full pipeline together: pixel memory -> distance_calc ->
// min_finder -> centroid_updater, all sequenced by fsm_controller.
// Loads pixels.mem and centroids_init.mem at simulation start (Icarus/Vivado
// simulation only - for real hardware these get loaded via UART/PMOD/BRAM
// init instead, that's a later-phase concern).

module kmeans_top #(
    parameter NUM_PIXELS     = 16,
    parameter NUM_ITERATIONS = 3,
    parameter DIST_WIDTH     = 12,
    parameter ACC_WIDTH      = 16,
    parameter CNT_WIDTH      = 5,
    parameter ADDR_WIDTH     = 4    // log2(NUM_PIXELS), 16 pixels -> 4 bits
) (
    input  wire clk,
    input  wire rst,
    input  wire start,
    output wire done,

    // final centroids exposed for easy checking / reporting
    output wire [7:0] final_c0r, final_c0g, final_c0b,
    output wire [7:0] final_c1r, final_c1g, final_c1b,
    output wire [7:0] final_c2r, final_c2g, final_c2b,
    output wire [7:0] final_c3r, final_c3g, final_c3b
);

    // ---- memories ----
    reg [23:0] pixel_mem        [0:NUM_PIXELS-1];
    reg [23:0] centroid_init_mem[0:3];
    reg [1:0]  cluster_id_mem   [0:NUM_PIXELS-1];  // final assignment per pixel

    initial begin
        $readmemh("pixels.mem", pixel_mem);
        $readmemh("centroids_init.mem", centroid_init_mem);
    end

    // ---- FSM ----
    wire [2:0] state;
    wire init_centroids, reset_acc, load_pixel, assign_pixel, accumulate, update_centroids;
    wire all_pixels_done;   // declared here, before use, for tools stricter than Icarus (e.g. ModelSim)
    wire cu_done;           // same reason - was previously declared lower down, causing a redeclaration error

    fsm_controller #(.NUM_ITERATIONS(NUM_ITERATIONS)) u_fsm (
        .clk(clk), .rst(rst), .start(start),
        .all_pixels_done(all_pixels_done),
        .divide_done(cu_done),
        .state(state),
        .init_centroids(init_centroids),
        .reset_acc(reset_acc),
        .load_pixel(load_pixel),
        .assign_pixel(assign_pixel),
        .accumulate(accumulate),
        .update_centroids(update_centroids),
        .done(done)
    );

    // ---- pixel address counter ----
    reg [ADDR_WIDTH-1:0] pixel_addr;
    assign all_pixels_done = (pixel_addr == NUM_PIXELS-1);

    always @(posedge clk or posedge rst) begin
        if (rst) pixel_addr <= 0;
        else if (reset_acc) pixel_addr <= 0;
        else if (accumulate && !all_pixels_done) pixel_addr <= pixel_addr + 1'b1;
    end

    wire [7:0] pr = pixel_mem[pixel_addr][23:16];
    wire [7:0] pg = pixel_mem[pixel_addr][15:8];
    wire [7:0] pb = pixel_mem[pixel_addr][7:0];

    // ---- centroid registers (the "official" current centroids) ----
    reg [7:0] c0r,c0g,c0b, c1r,c1g,c1b, c2r,c2g,c2b, c3r,c3g,c3b;

    wire [7:0] cu_new_c0r,cu_new_c0g,cu_new_c0b, cu_new_c1r,cu_new_c1g,cu_new_c1b;
    wire [7:0] cu_new_c2r,cu_new_c2g,cu_new_c2b, cu_new_c3r,cu_new_c3g,cu_new_c3b;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            c0r<=0;c0g<=0;c0b<=0; c1r<=0;c1g<=0;c1b<=0;
            c2r<=0;c2g<=0;c2b<=0; c3r<=0;c3g<=0;c3b<=0;
        end else if (init_centroids) begin
            c0r <= centroid_init_mem[0][23:16]; c0g <= centroid_init_mem[0][15:8]; c0b <= centroid_init_mem[0][7:0];
            c1r <= centroid_init_mem[1][23:16]; c1g <= centroid_init_mem[1][15:8]; c1b <= centroid_init_mem[1][7:0];
            c2r <= centroid_init_mem[2][23:16]; c2g <= centroid_init_mem[2][15:8]; c2b <= centroid_init_mem[2][7:0];
            c3r <= centroid_init_mem[3][23:16]; c3g <= centroid_init_mem[3][15:8]; c3b <= centroid_init_mem[3][7:0];
        end else if (cu_done) begin
            c0r<=cu_new_c0r; c0g<=cu_new_c0g; c0b<=cu_new_c0b;
            c1r<=cu_new_c1r; c1g<=cu_new_c1g; c1b<=cu_new_c1b;
            c2r<=cu_new_c2r; c2g<=cu_new_c2g; c2b<=cu_new_c2b;
            c3r<=cu_new_c3r; c3g<=cu_new_c3g; c3b<=cu_new_c3b;
        end
    end

    assign final_c0r=c0r; assign final_c0g=c0g; assign final_c0b=c0b;
    assign final_c1r=c1r; assign final_c1g=c1g; assign final_c1b=c1b;
    assign final_c2r=c2r; assign final_c2g=c2g; assign final_c2b=c2b;
    assign final_c3r=c3r; assign final_c3g=c3g; assign final_c3b=c3b;

    // ---- distance calculator (combinational) ----
    wire [DIST_WIDTH-1:0] dist0, dist1, dist2, dist3;

    distance_calc #(.DIST_WIDTH(DIST_WIDTH)) u_dist (
        .pr(pr), .pg(pg), .pb(pb),
        .c0r(c0r), .c0g(c0g), .c0b(c0b),
        .c1r(c1r), .c1g(c1g), .c1b(c1b),
        .c2r(c2r), .c2g(c2g), .c2b(c2b),
        .c3r(c3r), .c3g(c3g), .c3b(c3b),
        .dist0(dist0), .dist1(dist1), .dist2(dist2), .dist3(dist3)
    );

    // ---- min finder (combinational) ----
    wire [1:0] cluster_id_comb;

    min_finder #(.DIST_WIDTH(DIST_WIDTH)) u_min (
        .dist0(dist0), .dist1(dist1), .dist2(dist2), .dist3(dist3),
        .cluster_id(cluster_id_comb)
    );

    always @(posedge clk) begin
        if (accumulate) cluster_id_mem[pixel_addr] <= cluster_id_comb;
    end

    // ---- centroid updater (accumulate + divide) ----
    centroid_updater #(.ACC_WIDTH(ACC_WIDTH), .CNT_WIDTH(CNT_WIDTH)) u_cu (
        .clk(clk), .rst(rst),
        .accumulate(accumulate), .cluster_id(cluster_id_comb), .pr(pr), .pg(pg), .pb(pb),
        .reset_acc(reset_acc),
        .update(update_centroids),
        .old_c0r(c0r), .old_c0g(c0g), .old_c0b(c0b),
        .old_c1r(c1r), .old_c1g(c1g), .old_c1b(c1b),
        .old_c2r(c2r), .old_c2g(c2g), .old_c2b(c2b),
        .old_c3r(c3r), .old_c3g(c3g), .old_c3b(c3b),
        .new_c0r(cu_new_c0r), .new_c0g(cu_new_c0g), .new_c0b(cu_new_c0b),
        .new_c1r(cu_new_c1r), .new_c1g(cu_new_c1g), .new_c1b(cu_new_c1b),
        .new_c2r(cu_new_c2r), .new_c2g(cu_new_c2g), .new_c2b(cu_new_c2b),
        .new_c3r(cu_new_c3r), .new_c3g(cu_new_c3g), .new_c3b(cu_new_c3b),
        .done(cu_done)
    );

endmodule
