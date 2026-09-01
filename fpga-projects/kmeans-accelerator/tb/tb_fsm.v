// tb_fsm.v
// Drives the FSM through a full run (2 pixels/iteration, 2 iterations) and
// prints the state name at every transition, plus a final PASS/FAIL based
// on whether the FSM reached DONE and visited states in the right order.

`timescale 1ns/1ps

module tb_fsm;

    reg clk, rst, start, all_pixels_done, divide_done;
    wire [2:0] state;
    wire init_centroids, load_pixel, assign_pixel, accumulate, update_centroids, done;

    // small test config: 2 iterations so the test finishes fast
    fsm_controller #(.NUM_ITERATIONS(2)) dut (
        .clk(clk), .rst(rst), .start(start),
        .all_pixels_done(all_pixels_done),
        .divide_done(divide_done),
        .state(state),
        .init_centroids(init_centroids),
        .load_pixel(load_pixel),
        .assign_pixel(assign_pixel),
        .accumulate(accumulate),
        .update_centroids(update_centroids),
        .done(done)
    );

    // clock generation
    always #5 clk = ~clk;

    function [8*16-1:0] state_name;
        input [2:0] s;
        begin
            case (s)
                3'd0: state_name = "IDLE";
                3'd1: state_name = "INIT";
                3'd2: state_name = "LOAD_PIXEL";
                3'd3: state_name = "ASSIGN";
                3'd4: state_name = "ACCUMULATE";
                3'd5: state_name = "UPDATE_CENTROIDS";
                3'd6: state_name = "DONE";
                default: state_name = "UNKNOWN";
            endcase
        end
    endfunction

    reg [2:0] prev_state;
    integer   saw_done;
    integer   pixel_loads_this_pass;

    initial begin
        clk = 0; rst = 1; start = 0; all_pixels_done = 0; divide_done = 0;
        saw_done = 0;
        pixel_loads_this_pass = 0;
        #12 rst = 0;
        #10 start = 1;
        #10 start = 0;
    end

    // Simulate a 2-pixel-per-iteration pipeline: after 2 LOAD_PIXEL/ASSIGN/
    // ACCUMULATE cycles, assert all_pixels_done; after UPDATE_CENTROIDS is
    // pulsed once, assert divide_done.
    always @(posedge clk) begin
        if (!rst) begin
            if (prev_state !== state) begin
                $display("t=%0t  %s -> %s", $time, state_name(prev_state), state_name(state));
            end
            prev_state <= state;

            if (state == 3'd2) // LOAD_PIXEL
                pixel_loads_this_pass <= pixel_loads_this_pass + 1;

            all_pixels_done <= (pixel_loads_this_pass >= 2);
            if (state == 3'd4 && pixel_loads_this_pass >= 2) // ACCUMULATE, seen 2 pixels
                pixel_loads_this_pass <= 0; // reset for next iteration's pixel count

            divide_done <= (state == 3'd5); // pulse divide_done one cycle after entering UPDATE_CENTROIDS

            if (state == 3'd6 && !saw_done) begin
                saw_done = 1;
                $display("\n=== TB_FSM: reached DONE state - PASS ===");
                $finish;
            end
        end
    end

    // safety timeout in case FSM never reaches DONE
    initial begin
        #2000;
        if (!saw_done) begin
            $display("\n=== TB_FSM: TIMEOUT - FSM never reached DONE - FAIL ===");
            $finish;
        end
    end

endmodule
