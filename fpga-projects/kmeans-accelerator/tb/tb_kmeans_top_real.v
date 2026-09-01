// tb_kmeans_top.v
// Runs the full pipeline in simulation and checks:
// 1. Every pixel's final cluster ID matches expected_output.mem (Python golden)
// 2. Final centroids match expected_centroids_final.txt
// This is the proof-of-correctness testbench for the whole project.

`timescale 1ns/1ps

module tb_kmeans_top;

    reg clk, rst, start;
    wire done;
    wire [7:0] fc0r,fc0g,fc0b, fc1r,fc1g,fc1b, fc2r,fc2g,fc2b, fc3r,fc3g,fc3b;

    kmeans_top #(
        .NUM_PIXELS(64), .NUM_ITERATIONS(5),
        .DIST_WIDTH(12), .ACC_WIDTH(16), .CNT_WIDTH(7), .ADDR_WIDTH(6)
    ) dut (
        .clk(clk), .rst(rst), .start(start), .done(done),
        .final_c0r(fc0r), .final_c0g(fc0g), .final_c0b(fc0b),
        .final_c1r(fc1r), .final_c1g(fc1g), .final_c1b(fc1b),
        .final_c2r(fc2r), .final_c2g(fc2g), .final_c2b(fc2b),
        .final_c3r(fc3r), .final_c3g(fc3g), .final_c3b(fc3b)
    );

    always #5 clk = ~clk;

    reg [3:0] expected_cluster [0:63];
    reg [7:0] exp_c [0:11]; // 4 centroids x 3 channels, flattened: c0r,c0g,c0b,c1r,...

    integer i, errors;

    initial begin
        $readmemh("expected_output.mem", expected_cluster);

        // parse expected_centroids_final.txt (space-separated decimal, 4 lines of "r g b")
        // done in a separate step below with $fscanf for readability
    end

    integer fd, r_val, g_val, b_val, k;
    initial begin
        $dumpfile("kmeans_top.vcd");
        $dumpvars(0, tb_kmeans_top);
        clk = 0; rst = 1; start = 0; errors = 0;
        #12 rst = 0;
        #10 start = 1;
        #10 start = 0;

        wait(done == 1);
        #10;

        $display("=== Checking final cluster assignments ===");
        for (i = 0; i < 64; i = i + 1) begin
            if (dut.cluster_id_mem[i] === expected_cluster[i][1:0]) begin
                $display("Pixel %0d: cluster=%0d  PASS", i, dut.cluster_id_mem[i]);
            end else begin
                $display("Pixel %0d: got=%0d expected=%0d  FAIL", i, dut.cluster_id_mem[i], expected_cluster[i]);
                errors = errors + 1;
            end
        end

        $display("\n=== Checking final centroids ===");
        fd = $fopen("expected_centroids_final.txt", "r");
        k = 0;
        while (!$feof(fd) && k < 4) begin
            r_val = $fscanf(fd, "%d %d %d\n", r_val, g_val, b_val);
            // r_val gets overwritten by fscanf return count; re-read properly below
            k = k + 1;
        end
        $fclose(fd);

        // Re-open and parse cleanly (workaround for $fscanf return-value quirk above)
        fd = $fopen("expected_centroids_final.txt", "r");
        begin : centroid_check
            integer rr, gg, bb, dummy;
            dummy = $fscanf(fd, "%d %d %d\n", rr, gg, bb);
            if (fc0r===rr && fc0g===gg && fc0b===bb) $display("Centroid0: (%0d,%0d,%0d)  PASS", fc0r,fc0g,fc0b);
            else begin $display("Centroid0: got=(%0d,%0d,%0d) expected=(%0d,%0d,%0d)  FAIL", fc0r,fc0g,fc0b,rr,gg,bb); errors=errors+1; end

            dummy = $fscanf(fd, "%d %d %d\n", rr, gg, bb);
            if (fc1r===rr && fc1g===gg && fc1b===bb) $display("Centroid1: (%0d,%0d,%0d)  PASS", fc1r,fc1g,fc1b);
            else begin $display("Centroid1: got=(%0d,%0d,%0d) expected=(%0d,%0d,%0d)  FAIL", fc1r,fc1g,fc1b,rr,gg,bb); errors=errors+1; end

            dummy = $fscanf(fd, "%d %d %d\n", rr, gg, bb);
            if (fc2r===rr && fc2g===gg && fc2b===bb) $display("Centroid2: (%0d,%0d,%0d)  PASS", fc2r,fc2g,fc2b);
            else begin $display("Centroid2: got=(%0d,%0d,%0d) expected=(%0d,%0d,%0d)  FAIL", fc2r,fc2g,fc2b,rr,gg,bb); errors=errors+1; end

            dummy = $fscanf(fd, "%d %d %d\n", rr, gg, bb);
            if (fc3r===rr && fc3g===gg && fc3b===bb) $display("Centroid3: (%0d,%0d,%0d)  PASS", fc3r,fc3g,fc3b);
            else begin $display("Centroid3: got=(%0d,%0d,%0d) expected=(%0d,%0d,%0d)  FAIL", fc3r,fc3g,fc3b,rr,gg,bb); errors=errors+1; end
        end
        $fclose(fd);

        if (errors == 0)
            $display("\n=== TB_KMEANS_TOP: ALL TESTS PASSED - FULL PIPELINE VERIFIED ===");
        else
            $display("\n=== TB_KMEANS_TOP: %0d TEST(S) FAILED ===", errors);

        $finish;
    end

    // safety timeout
    initial begin
        #100000;
        if (!done) begin
            $display("=== TB_KMEANS_TOP: TIMEOUT - design never finished ===");
            $finish;
        end
    end

endmodule
