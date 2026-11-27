module uart_rx #(parameter CLKS_PER_BIT = 868) (
    input clk, input rst, input rx,
    output reg [7:0] rx_data, output reg rx_valid
);
    reg rx_s1 = 1'b1, rx_s2 = 1'b1;   // 2-FF synchroniser for the async RX pin
    always @(posedge clk) begin rx_s1 <= rx; rx_s2 <= rx_s1; end
    reg [2:0] state;
    reg [15:0] clk_cnt;
    reg [2:0] bit_cnt;

    localparam IDLE=0, START=1, DATA=2, STOP=3;

    always @(posedge clk or posedge rst) begin
        if(rst) begin state<=IDLE; rx_valid<=0; clk_cnt<=0; bit_cnt<=0; end
        else begin
            rx_valid <= 0;
            case(state)
                IDLE: if(rx_s2==0) begin state<=START; clk_cnt<=CLKS_PER_BIT/2; end
                START: if(clk_cnt==0) begin state<=DATA; clk_cnt<=CLKS_PER_BIT; bit_cnt<=0; end else clk_cnt<=clk_cnt-1;
                DATA: if(clk_cnt==0) begin
                        rx_data[bit_cnt] <= rx_s2;
                        clk_cnt<=CLKS_PER_BIT;
                        if(bit_cnt==7) state<=STOP; else bit_cnt<=bit_cnt+1;
                      end else clk_cnt<=clk_cnt-1;
                STOP: if(clk_cnt==0) begin rx_valid<=1; state<=IDLE; end else clk_cnt<=clk_cnt-1;
            endcase
        end
    end
endmodule

module uart_tx #(parameter CLKS_PER_BIT = 868) (
    input clk, input rst, input tx_start, input [7:0] tx_data,
    output reg tx, output reg tx_busy
);
    reg [2:0] state;
    reg [15:0] clk_cnt;
    reg [2:0] bit_cnt;
    reg [7:0] tx_reg;

    localparam IDLE=0, START=1, DATA=2, STOP=3;

    always @(posedge clk or posedge rst) begin
        if(rst) begin state<=IDLE; tx<=1; tx_busy<=0; clk_cnt<=0; bit_cnt<=0; end
        else begin
            case(state)
                IDLE: begin
                    tx<=1; tx_busy<=0;
                    if(tx_start) begin tx_busy<=1; tx_reg<=tx_data; state<=START; clk_cnt<=CLKS_PER_BIT; end
                end
                START: begin tx<=0; if(clk_cnt==0) begin state<=DATA; clk_cnt<=CLKS_PER_BIT; bit_cnt<=0; end else clk_cnt<=clk_cnt-1; end
                DATA: begin tx<=tx_reg[bit_cnt]; if(clk_cnt==0) begin clk_cnt<=CLKS_PER_BIT; if(bit_cnt==7) state<=STOP; else bit_cnt<=bit_cnt+1; end else clk_cnt<=clk_cnt-1; end
                STOP: begin tx<=1; if(clk_cnt==0) state<=IDLE; else clk_cnt<=clk_cnt-1; end
            endcase
        end
    end
endmodule
