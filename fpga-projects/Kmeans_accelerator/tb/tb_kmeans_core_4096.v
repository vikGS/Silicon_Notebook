`timescale 1ns/1ps
module tb_core;
  reg clk=0, rst=1, start=0, we=0; reg [11:0] addr=0; reg [23:0] data=0; wire done; wire [1:0] cid;
  wire [7:0] c0r,c0g,c0b,c1r,c1g,c1b,c2r,c2g,c2b,c3r,c3g,c3b;
  always #5 clk=~clk;
  kmeans_top #(.NUM_PIXELS(4096),.ADDR_WIDTH(12),.NUM_ITERATIONS(5),.ACC_WIDTH(20),.CNT_WIDTH(13)) dut(
    .clk(clk),.rst(rst),.start(start),.done(done),
    .host_pixel_we(we),.host_pixel_addr(addr),.host_pixel_data(data),
    .host_centroid_we(1'b0),.host_centroid_addr(2'b0),.host_centroid_data(24'b0),.host_cluster_id_read(cid),
    .final_c0r(c0r),.final_c0g(c0g),.final_c0b(c0b),.final_c1r(c1r),.final_c1g(c1g),.final_c1b(c1b),
    .final_c2r(c2r),.final_c2g(c2g),.final_c2b(c2b),.final_c3r(c3r),.final_c3g(c3g),.final_c3b(c3b));
  integer fi,k,p,fo; reg [7:0] r,g,b;
  initial begin
    fi=$fopen("pix4096.txt","r"); fo=$fopen("core4096.txt","w");
    #50 rst=0; #50;
    for(p=0;p<4096;p=p+1) begin k=$fscanf(fi,"%d %d %d\n",r,g,b); @(posedge clk); #1 we=1; addr=p; data={r,g,b}; end
    @(posedge clk); #1 we=0; @(posedge clk); #1 start=1; @(posedge clk); #1 start=0;
    wait(done); @(posedge clk);
    $fdisplay(fo,"%0d\n%0d\n%0d\n%0d\n%0d\n%0d\n%0d\n%0d\n%0d\n%0d\n%0d\n%0d",c0r,c0g,c0b,c1r,c1g,c1b,c2r,c2g,c2b,c3r,c3g,c3b);
    for(p=0;p<4096;p=p+1) begin @(posedge clk); #1 addr=p; @(posedge clk); @(posedge clk); #1 $fdisplay(fo,"%0d",cid); end
    $finish;
  end
endmodule
