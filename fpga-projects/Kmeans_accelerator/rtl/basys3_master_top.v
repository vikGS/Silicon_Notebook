module basys3_master_top #(
    parameter IMG_PIXELS = 4096,   // 64x64. (Python IMG_SIZE must match: IMG_PIXELS = IMG_SIZE^2)
    parameter ADDR_W     = 12      // log2(IMG_PIXELS)
) (
    input  wire clk,
    input  wire rst,
    input  wire uart_rx,
    output wire uart_tx,
    output wire led_rx_done,   // LD0: all pixels received from PC
    output wire led_tx_done    // LD1: all results sent back to PC
);

    wire [7:0] rx_data;
    wire rx_valid;
    reg  [7:0] tx_data;
    reg  tx_start;
    wire tx_busy;

    uart_rx #(.CLKS_PER_BIT(868)) u_rx (
        .clk(clk), .rst(rst), .rx(uart_rx), .rx_data(rx_data), .rx_valid(rx_valid)
    );

    uart_tx #(.CLKS_PER_BIT(868)) u_tx (
        .clk(clk), .rst(rst), .tx_start(tx_start), .tx_data(tx_data), .tx(uart_tx), .tx_busy(tx_busy)
    );

    reg  [ADDR_W-1:0] host_addr;
    reg  [23:0] host_pixel_in;
    reg  host_we;
    reg  kmeans_start;
    wire kmeans_done;
    wire [1:0] cluster_id_out;

    wire [7:0] c0r, c0g, c0b, c1r, c1g, c1b, c2r, c2g, c2b, c3r, c3g, c3b;

    // Instantiating for exactly 64 pixels
    kmeans_top #(
        .NUM_PIXELS(IMG_PIXELS), .ADDR_WIDTH(ADDR_W), .NUM_ITERATIONS(5),
        .ACC_WIDTH($clog2(IMG_PIXELS*255+1)), .CNT_WIDTH($clog2(IMG_PIXELS)+1)
    ) u_kmeans (
        .clk(clk), .rst(rst), .start(kmeans_start), .done(kmeans_done),
        .host_pixel_we(host_we), .host_pixel_addr(host_addr), .host_pixel_data(host_pixel_in),
        .host_centroid_we(1'b0), .host_centroid_addr(2'b0), .host_centroid_data(24'b0),
        .host_cluster_id_read(cluster_id_out),
        .final_c0r(c0r), .final_c0g(c0g), .final_c0b(c0b),
        .final_c1r(c1r), .final_c1g(c1g), .final_c1b(c1b),
        .final_c2r(c2r), .final_c2g(c2g), .final_c2b(c2b),
        .final_c3r(c3r), .final_c3g(c3g), .final_c3b(c3b)
    );

    localparam S_RX_PIXELS         = 4'd0;
    localparam S_RUN_KMEANS        = 4'd1;
    localparam S_TX_CENTROIDS      = 4'd2;
    localparam S_TX_CENT_WAIT_B    = 4'd3;
    localparam S_TX_CENT_WAIT_D    = 4'd4;
    localparam S_TX_CLUSTERS_FETCH = 4'd5;
    localparam S_TX_CLUSTERS       = 4'd6;
    localparam S_TX_CLUS_WAIT_B    = 4'd7;
    localparam S_TX_CLUS_WAIT_D    = 4'd8;
    localparam S_DONE              = 4'd9;

    reg [3:0] state;
    reg [2:0] rx_byte_cnt;
    reg [3:0] tx_centroid_cnt;

    assign led_rx_done = (state != S_RX_PIXELS);   // ON once all 192 bytes received
    assign led_tx_done = (state == S_DONE);        // ON once all 76 result bytes sent

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= S_RX_PIXELS;
            host_addr <= 0;
            host_we <= 0;
            kmeans_start <= 0;
            rx_byte_cnt <= 0;
            tx_start <= 0;
            tx_centroid_cnt <= 0;
        end else begin
            host_we <= 0;
            kmeans_start <= 0;
            tx_start <= 0;

            // advance write address only AFTER the write cycle (host_we=1) has used it
            if (host_we && state == S_RX_PIXELS) host_addr <= host_addr + 1;
            case (state)
                S_RX_PIXELS: begin
                    if (rx_valid) begin
                        host_pixel_in <= {host_pixel_in[15:0], rx_data};
                        rx_byte_cnt <= rx_byte_cnt + 1;
                        if (rx_byte_cnt == 2) begin
                            host_we <= 1;
                            rx_byte_cnt <= 0;
                            if (host_addr == IMG_PIXELS-1) begin // Scaled to 64 pixels
                                state <= S_RUN_KMEANS;
                                kmeans_start <= 1;
                            end
                        end
                    end
                end

                S_RUN_KMEANS: begin
                    if (kmeans_done) begin
                        state <= S_TX_CENTROIDS;
                        tx_centroid_cnt <= 0;
                    end
                end

                S_TX_CENTROIDS: begin
                    tx_start <= 1;
                    case(tx_centroid_cnt)
                        0: tx_data <= c0r; 1: tx_data <= c0g; 2: tx_data <= c0b;
                        3: tx_data <= c1r; 4: tx_data <= c1g; 5: tx_data <= c1b;
                        6: tx_data <= c2r; 7: tx_data <= c2g; 8: tx_data <= c2b;
                        9: tx_data <= c3r; 10: tx_data <= c3g; 11: tx_data <= c3b;
                    endcase
                    state <= S_TX_CENT_WAIT_B;
                end

                S_TX_CENT_WAIT_B: begin
                    if (tx_busy) state <= S_TX_CENT_WAIT_D;
                end

                S_TX_CENT_WAIT_D: begin
                    if (!tx_busy) begin
                        if (tx_centroid_cnt == 11) begin
                            state <= S_TX_CLUSTERS_FETCH;
                            host_addr <= 0;
                        end else begin
                            tx_centroid_cnt <= tx_centroid_cnt + 1;
                            state <= S_TX_CENTROIDS;
                        end
                    end
                end

                S_TX_CLUSTERS_FETCH: begin
                    state <= S_TX_CLUSTERS; // 1 cycle wait for BRAM
                end

                S_TX_CLUSTERS: begin
                    tx_start <= 1;
                    tx_data <= {6'b0, cluster_id_out};
                    state <= S_TX_CLUS_WAIT_B;
                end

                S_TX_CLUS_WAIT_B: begin
                    if (tx_busy) state <= S_TX_CLUS_WAIT_D;
                end

                S_TX_CLUS_WAIT_D: begin
                    if (!tx_busy) begin
                        if (host_addr == IMG_PIXELS-1) begin // Scaled to 64 pixels
                            state <= S_DONE;
                        end else begin
                            host_addr <= host_addr + 1;
                            state <= S_TX_CLUSTERS_FETCH;
                        end
                    end
                end

                S_DONE: begin
                    // Done. Await physical reset.
                end
            endcase
        end
    end
endmodule
