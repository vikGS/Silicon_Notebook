module kmeans_top #(
    parameter NUM_PIXELS     = 4096,
    parameter NUM_ITERATIONS = 5,
    parameter DIST_WIDTH     = 12,
    parameter ACC_WIDTH      = 20,   // 4096 px * 255 = 1,044,480 < 2^20
    parameter CNT_WIDTH      = 13,   // up to 4096 pixels in one cluster
    parameter ADDR_WIDTH     = 12
) (
    input  wire clk, input  wire rst, input  wire start, output wire done,

    input  wire                  host_pixel_we,
    input  wire [ADDR_WIDTH-1:0] host_pixel_addr,
    input  wire [23:0]           host_pixel_data,
    input  wire                  host_centroid_we,
    input  wire [1:0]            host_centroid_addr,
    input  wire [23:0]           host_centroid_data,
    output reg  [1:0]            host_cluster_id_read,

    output wire [7:0] final_c0r, final_c0g, final_c0b,
    output wire [7:0] final_c1r, final_c1g, final_c1b,
    output wire [7:0] final_c2r, final_c2g, final_c2b,
    output wire [7:0] final_c3r, final_c3g, final_c3b
);
    (* ram_style = "block" *) reg [23:0] pixel_mem      [0:NUM_PIXELS-1];   // simple dual-port BRAM
    (* ram_style = "block" *) reg [1:0]  cluster_id_mem [0:NUM_PIXELS-1];   // simple dual-port BRAM

    // Initial centroids = 4 pixels sampled while the image streams in (no extra data from the PC).
    // Sampled at 0, N/4, N/2, 3N/4 so the seeds come from the image instead of fixed R/G/B/Y.
    localparam [ADDR_WIDTH-1:0] SEED1 = NUM_PIXELS/4;
    localparam [ADDR_WIDTH-1:0] SEED2 = NUM_PIXELS/2;
    localparam [ADDR_WIDTH-1:0] SEED3 = (3*NUM_PIXELS)/4;
    reg [23:0] seed0, seed1, seed2, seed3;
    always @(posedge clk) if (host_pixel_we) begin
        if (host_pixel_addr == {ADDR_WIDTH{1'b0}}) seed0 <= host_pixel_data;
        if (host_pixel_addr == SEED1)              seed1 <= host_pixel_data;
        if (host_pixel_addr == SEED2)              seed2 <= host_pixel_data;
        if (host_pixel_addr == SEED3)              seed3 <= host_pixel_data;
    end

    always @(posedge clk) begin
        if (host_pixel_we) pixel_mem[host_pixel_addr] <= host_pixel_data;
        host_cluster_id_read <= cluster_id_mem[host_pixel_addr];
    end

    wire [3:0] state;
    wire init_centroids, reset_acc, load_pixel, assign_pixel, accumulate, update_centroids;
    wire all_pixels_done, cu_done;

    fsm_controller #(.NUM_ITERATIONS(NUM_ITERATIONS)) u_fsm (
        .clk(clk), .rst(rst), .start(start), .all_pixels_done(all_pixels_done), .divide_done(cu_done),
        .state(state), .init_centroids(init_centroids), .reset_acc(reset_acc), .load_pixel(load_pixel),
        .assign_pixel(assign_pixel), .accumulate(accumulate), .update_centroids(update_centroids), .done(done), .idle_out()
    );

    reg [ADDR_WIDTH-1:0] pixel_addr;
    assign all_pixels_done = (pixel_addr == NUM_PIXELS-1);

    always @(posedge clk or posedge rst) begin
        if (rst) pixel_addr <= 0;
        else if (reset_acc) pixel_addr <= 0;
        else if (accumulate && !all_pixels_done) pixel_addr <= pixel_addr + 1'b1;
    end

    // Pipeline stage A: register the pixel read (breaks RAM-read -> distance path)
    reg [23:0] pix_q;
    always @(posedge clk) pix_q <= pixel_mem[pixel_addr];     // 1-cycle synchronous BRAM read
    wire [7:0] pr = pix_q[23:16];
    wire [7:0] pg = pix_q[15:8];
    wire [7:0] pb = pix_q[7:0];

    reg [7:0] c0r,c0g,c0b, c1r,c1g,c1b, c2r,c2g,c2b, c3r,c3g,c3b;
    wire [7:0] cu_new_c0r,cu_new_c0g,cu_new_c0b, cu_new_c1r,cu_new_c1g,cu_new_c1b;
    wire [7:0] cu_new_c2r,cu_new_c2g,cu_new_c2b, cu_new_c3r,cu_new_c3g,cu_new_c3b;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            c0r<=0;c0g<=0;c0b<=0; c1r<=0;c1g<=0;c1b<=0;
            c2r<=0;c2g<=0;c2b<=0; c3r<=0;c3g<=0;c3b<=0;
        end else if (init_centroids) begin
            c0r <= seed0[23:16]; c0g <= seed0[15:8]; c0b <= seed0[7:0];
            c1r <= seed1[23:16]; c1g <= seed1[15:8]; c1b <= seed1[7:0];
            c2r <= seed2[23:16]; c2g <= seed2[15:8]; c2b <= seed2[7:0];
            c3r <= seed3[23:16]; c3g <= seed3[15:8]; c3b <= seed3[7:0];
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

    wire [DIST_WIDTH-1:0] dist0_w, dist1_w, dist2_w, dist3_w;
    // Pipeline stage B: register the four Manhattan distances
    reg  [DIST_WIDTH-1:0] dist0, dist1, dist2, dist3;
    always @(posedge clk) begin
        dist0 <= dist0_w; dist1 <= dist1_w; dist2 <= dist2_w; dist3 <= dist3_w;
    end
    distance_calc #(.DIST_WIDTH(DIST_WIDTH)) u_dist (
        .pr(pr), .pg(pg), .pb(pb), .c0r(c0r), .c0g(c0g), .c0b(c0b), .c1r(c1r), .c1g(c1g), .c1b(c1b),
        .c2r(c2r), .c2g(c2g), .c2b(c2b), .c3r(c3r), .c3g(c3g), .c3b(c3b),
        .dist0(dist0_w), .dist1(dist1_w), .dist2(dist2_w), .dist3(dist3_w)
    );

    wire [1:0] cluster_id_w;
    // Pipeline stage C: register the winning cluster id
    reg  [1:0] cluster_id_comb;
    always @(posedge clk) cluster_id_comb <= cluster_id_w;
    min_finder #(.DIST_WIDTH(DIST_WIDTH)) u_min (
        .dist0(dist0), .dist1(dist1), .dist2(dist2), .dist3(dist3), .cluster_id(cluster_id_w)
    );

    always @(posedge clk) begin
        if (accumulate) cluster_id_mem[pixel_addr] <= cluster_id_comb;
    end

    centroid_updater #(.ACC_WIDTH(ACC_WIDTH), .CNT_WIDTH(CNT_WIDTH)) u_cu (
        .clk(clk), .rst(rst), .accumulate(accumulate), .cluster_id(cluster_id_comb), .pr(pr), .pg(pg), .pb(pb),
        .reset_acc(reset_acc), .update(update_centroids),
        .old_c0r(c0r), .old_c0g(c0g), .old_c0b(c0b), .old_c1r(c1r), .old_c1g(c1g), .old_c1b(c1b),
        .old_c2r(c2r), .old_c2g(c2g), .old_c2b(c2b), .old_c3r(c3r), .old_c3g(c3g), .old_c3b(c3b),
        .new_c0r(cu_new_c0r), .new_c0g(cu_new_c0g), .new_c0b(cu_new_c0b),
        .new_c1r(cu_new_c1r), .new_c1g(cu_new_c1g), .new_c1b(cu_new_c1b),
        .new_c2r(cu_new_c2r), .new_c2g(cu_new_c2g), .new_c2b(cu_new_c2b),
        .new_c3r(cu_new_c3r), .new_c3g(cu_new_c3g), .new_c3b(cu_new_c3b),
        .done(cu_done)
    );

endmodule
