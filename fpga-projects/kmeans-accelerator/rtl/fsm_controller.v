// fsm_controller.v
// Master FSM sequencing the whole pipeline.
//
// States: IDLE -> INIT -> LOAD_PIXEL <-> ACCUMULATE (loop per pixel, K-1 times)
//         -> UPDATE_CENTROIDS -> back to INIT for next iteration, or DONE.
//
// Bug fixed from the first draft: 'init_centroids' (loading the FIXED
// starting colors) must only fire on iteration 0. Accumulators, however,
// must reset EVERY iteration (reset_acc) - each pass needs fresh sums.
// The original version incorrectly reloaded fixed centroids every pass,
// which would have overwritten converged centroids each iteration.

module fsm_controller #(
    parameter NUM_ITERATIONS = 3
) (
    input  wire clk,
    input  wire rst,
    input  wire start,
    input  wire all_pixels_done,   // asserted while processing the last pixel of a pass
    input  wire divide_done,       // from centroid_updater: new centroids ready

    output reg  [2:0] state,
    output reg  init_centroids,    // pulse: load FIXED starting centroids (iteration 0 only)
    output reg  reset_acc,         // pulse: clear accumulators (every iteration)
    output reg  load_pixel,        // pulse: fetch next pixel
    output reg  assign_pixel,      // pulse: distance_calc + min_finder valid this cycle
    output reg  accumulate,        // pulse: add pixel into its cluster's sums
    output reg  update_centroids,  // pulse: trigger divide/average step
    output reg  done
);

    localparam IDLE             = 3'd0;
    localparam INIT             = 3'd1;
    localparam LOAD_PIXEL       = 3'd2;
    localparam ASSIGN           = 3'd3;
    localparam ACCUMULATE       = 3'd4;
    localparam UPDATE_CENTROIDS = 3'd5;
    localparam DONE             = 3'd6;

    reg [$clog2(NUM_ITERATIONS+1)-1:0] iter_count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state            <= IDLE;
            iter_count       <= 0;
            init_centroids   <= 0;
            reset_acc        <= 0;
            load_pixel       <= 0;
            assign_pixel     <= 0;
            accumulate       <= 0;
            update_centroids <= 0;
            done             <= 0;
        end else begin
            init_centroids   <= 0;
            reset_acc        <= 0;
            load_pixel       <= 0;
            assign_pixel     <= 0;
            accumulate       <= 0;
            update_centroids <= 0;
            done             <= 0;

            case (state)
                IDLE: begin
                    if (start) state <= INIT;
                end

                INIT: begin
                    if (iter_count == 0)
                        init_centroids <= 1;   // fixed centroids only on the first pass
                    reset_acc <= 1;             // accumulators reset every pass
                    state <= LOAD_PIXEL;
                end

                LOAD_PIXEL: begin
                    load_pixel <= 1;
                    state <= ASSIGN;
                end

                ASSIGN: begin
                    assign_pixel <= 1;
                    state <= ACCUMULATE;
                end

                ACCUMULATE: begin
                    accumulate <= 1;
                    if (all_pixels_done)
                        state <= UPDATE_CENTROIDS;
                    else
                        state <= LOAD_PIXEL;
                end

                UPDATE_CENTROIDS: begin
                    update_centroids <= 1;
                    if (divide_done) begin
                        if (iter_count == NUM_ITERATIONS - 1) begin
                            state <= DONE;
                        end else begin
                            iter_count <= iter_count + 1;
                            state <= INIT;
                        end
                    end
                end

                DONE: begin
                    done <= 1;
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule
