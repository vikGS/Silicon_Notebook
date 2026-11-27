`timescale 1ns/1ps
module tb #(parameter N=64, parameter AW=6);
  reg clk=0, rst=1, rx=1; wire tx, led_rx_done, led_tx_done;
  always #5 clk=~clk;
  basys3_master_top #(.IMG_PIXELS(N),.ADDR_W(AW)) dut(.clk(clk),.rst(rst),.uart_rx(rx),.uart_tx(tx),.led_rx_done(led_rx_done),.led_tx_done(led_tx_done));
  task send(input [7:0] b); integer i; begin
    rx=0; #8680; for(i=0;i<8;i=i+1) begin rx=b[i]; #8680; end rx=1; #8680; end endtask
  integer p, fi, k; reg [7:0] r,g,bb;
  initial begin
    if (N==64) fi=$fopen("pix64.txt","r"); else fi=$fopen("pix4096.txt","r");
    #100 rst=0; #1000;
    for(p=0;p<N;p=p+1) begin k=$fscanf(fi,"%d %d %d\n",r,g,bb); send(r); send(g); send(bb); end
    $display("LD0 (rx_done)=%b after send", led_rx_done);
    wait(led_tx_done); $display("LD1 (tx_done)=1 at %0t, LD0=%b", $time, led_rx_done);
    #100000 $finish;
  end
  // UART TX capture
  reg [7:0] cap; integer n=0, j; integer fo;
  initial begin if (N==64) fo=$fopen("out64.txt","w"); else fo=$fopen("out4096.txt","w"); end
  always @(negedge tx) begin
    #4340; for(j=0;j<8;j=j+1) begin #8680; cap[j]=tx; end
    $fdisplay(fo,"%0d",cap); n=n+1; end
endmodule
