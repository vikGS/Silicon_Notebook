// tb_centroid_updater.v
// Feeds the 16 pixels with their known Python-golden cluster assignments,
// then checks the divided-out centroids match Python's iteration-0 result:
// [(11,11,11), (200,20,23), (21,202,20), (21,21,197)]

`timescale 1ns/1ps

module tb_centroid_updater;

    reg clk, rst, accumulate, reset_acc, update;
    reg [1:0] cluster_id;
    reg [7:0] pr, pg, pb;
    reg [7:0] old_c0r,old_c0g,old_c0b, old_c1r,old_c1g,old_c1b;
    reg [7:0] old_c2r,old_c2g,old_c2b, old_c3r,old_c3g,old_c3b;
    wire [7:0] new_c0r,new_c0g,new_c0b, new_c1r,new_c1g,new_c1b;
    wire [7:0] new_c2r,new_c2g,new_c2b, new_c3r,new_c3g,new_c3b;
    wire done;

    integer errors;

    centroid_updater #(.ACC_WIDTH(16), .CNT_WIDTH(5)) dut (
        .clk(clk), .rst(rst),
        .accumulate(accumulate), .cluster_id(cluster_id), .pr(pr), .pg(pg), .pb(pb),
        .reset_acc(reset_acc),
        .update(update),
        .old_c0r(old_c0r), .old_c0g(old_c0g), .old_c0b(old_c0b),
        .old_c1r(old_c1r), .old_c1g(old_c1g), .old_c1b(old_c1b),
        .old_c2r(old_c2r), .old_c2g(old_c2g), .old_c2b(old_c2b),
        .old_c3r(old_c3r), .old_c3g(old_c3g), .old_c3b(old_c3b),
        .new_c0r(new_c0r), .new_c0g(new_c0g), .new_c0b(new_c0b),
        .new_c1r(new_c1r), .new_c1g(new_c1g), .new_c1b(new_c1b),
        .new_c2r(new_c2r), .new_c2g(new_c2g), .new_c2b(new_c2b),
        .new_c3r(new_c3r), .new_c3g(new_c3g), .new_c3b(new_c3b),
        .done(done)
    );

    always #5 clk = ~clk;

    // 16 pixels, their known iteration-0 cluster assignments (0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3)
    reg [7:0] px_r [0:15];
    reg [7:0] px_g [0:15];
    reg [7:0] px_b [0:15];
    reg [1:0] px_cluster [0:15];

    task check(input [7:0] got, input [7:0] exp, input [63:0] label);
        begin
            if (got === exp) $display("%s: got=%0d expected=%0d  PASS", label, got, exp);
            else begin
                $display("%s: got=%0d expected=%0d  FAIL", label, got, exp);
                errors = errors + 1;
            end
        end
    endtask

    integer i;
    initial begin
        clk = 0; rst = 1; accumulate = 0; reset_acc = 0; update = 0; cluster_id = 0;
        errors = 0;

        // pixel data (matches kmeans_golden.py exactly)
        px_r[0]=12;  px_g[0]=15;  px_b[0]=8;   px_cluster[0]=0;
        px_r[1]=8;   px_g[1]=12;  px_b[1]=10;  px_cluster[1]=0;
        px_r[2]=15;  px_g[2]=8;   px_b[2]=12;  px_cluster[2]=0;
        px_r[3]=10;  px_g[3]=10;  px_b[3]=14;  px_cluster[3]=0;
        px_r[4]=190; px_g[4]=25;  px_b[4]=30;  px_cluster[4]=1;
        px_r[5]=205; px_g[5]=15;  px_b[5]=18;  px_cluster[5]=1;
        px_r[6]=198; px_g[6]=22;  px_b[6]=25;  px_cluster[6]=1;
        px_r[7]=210; px_g[7]=18;  px_b[7]=20;  px_cluster[7]=1;
        px_r[8]=25;  px_g[8]=210; px_b[8]=18;  px_cluster[8]=2;
        px_r[9]=18;  px_g[9]=195; px_b[9]=22;  px_cluster[9]=2;
        px_r[10]=22; px_g[10]=205; px_b[10]=15; px_cluster[10]=2;
        px_r[11]=20; px_g[11]=198; px_b[11]=25; px_cluster[11]=2;
        px_r[12]=18; px_g[12]=22; px_b[12]=195; px_cluster[12]=3;
        px_r[13]=25; px_g[13]=18; px_b[13]=205; px_cluster[13]=3;
        px_r[14]=20; px_g[14]=25; px_b[14]=198; px_cluster[14]=3;
        px_r[15]=22; px_g[15]=20; px_b[15]=190; px_cluster[15]=3;

        old_c0r=12;  old_c0g=15;  old_c0b=8;
        old_c1r=190; old_c1g=25;  old_c1b=30;
        old_c2r=25;  old_c2g=210; old_c2b=18;
        old_c3r=18;  old_c3g=22;  old_c3b=195;

        #12 rst = 0;
        #10 reset_acc = 1; #10 reset_acc = 0;

        // accumulate all 16 pixels, one per clock
        for (i = 0; i < 16; i = i + 1) begin
            @(posedge clk);
            pr = px_r[i]; pg = px_g[i]; pb = px_b[i]; cluster_id = px_cluster[i];
            accumulate = 1;
            @(posedge clk);
            accumulate = 0;
        end

        @(posedge clk);
        update = 1;
        @(posedge clk);
        update = 0;
        #10; // let registered outputs settle

        // Python golden result for iteration 0: (11,11,11) (200,20,23) (21,202,20) (21,21,197)
        check(new_c0r, 11,  "c0.r"); check(new_c0g, 11,  "c0.g"); check(new_c0b, 11,  "c0.b");
        check(new_c1r, 200, "c1.r"); check(new_c1g, 20,  "c1.g"); check(new_c1b, 23,  "c1.b");
        check(new_c2r, 21,  "c2.r"); check(new_c2g, 202, "c2.g"); check(new_c2b, 20,  "c2.b");
        check(new_c3r, 21,  "c3.r"); check(new_c3g, 21,  "c3.g"); check(new_c3b, 197, "c3.b");

        if (errors == 0)
            $display("\n=== TB_CENTROID_UPDATER: ALL TESTS PASSED ===");
        else
            $display("\n=== TB_CENTROID_UPDATER: %0d TEST(S) FAILED ===", errors);

        $finish;
    end

endmodule
