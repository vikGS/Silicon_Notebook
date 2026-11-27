// fsm_controller.v
// SYNTHESIZABLE VERSION for Zybo/Vivado Implementation

module fsm_controller #(
    parameter NUM_ITERATIONS = 3
) (
    input  wire clk,
    input  wire rst,
    input  wire start,
    input  wire all_pixels_done,   
    input  wire divide_done,       

    output reg  [2:0] state,
    output reg  init_centroids,    
    output reg  reset_acc,         
    output reg  load_pixel,        
    output reg  assign_pixel,      
    output reg  accumulate,        
    output reg  update_centroids,  
    output reg  done,
    output wire idle_out           // NEW: Tells Zynq ARM processor the core is ready
);

    localparam IDLE             = 3'd0;
    localparam INIT             = 3'd1;
    localparam LOAD_PIXEL       = 3'd2;
    localparam ASSIGN           = 3'd3;
    localparam ACCUMULATE       = 3'd4;
    localparam UPDATE_CENTROIDS = 3'd5;
    localparam DONE             = 3'd6;
    localparam WAIT_DIVIDE      = 3'd7;

    reg [$clog2(NUM_ITERATIONS+1)-1:0] iter_count;
    
    assign idle_out = (state == IDLE); // Expose idle status to host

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
                        init_centroids <= 1;   
                    reset_acc <= 1;             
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
                    update_centroids <= 1;      // ONE-cycle pulse to start the dividers
                    state <= WAIT_DIVIDE;
                end
                WAIT_DIVIDE: begin              // update stays 0 here so dividers can run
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