// tb_min_finder.v
// Self-checking testbench: feeds distances from distances_mock.txt,
// compares min_finder output against cluster_assignments_reference.txt.
// Prints PASS/FAIL per pixel automatically - no manual waveform inspection needed.

`timescale 1ns/1ps

module tb_min_finder;

    reg  [11:0] dist [0:3];
    reg  [1:0]  cluster_id;
    wire [1:0]  dut_cluster_id;

    reg  [11:0] dist_mem [0:15];      // flattened: 4 pixels x 4 distances
    reg  [1:0]  expected_mem [0:3];   // expected cluster id per pixel

    integer i, errors;

    min_finder #(.DIST_WIDTH(12)) dut (
        .dist0(dist[0]),
        .dist1(dist[1]),
        .dist2(dist[2]),
        .dist3(dist[3]),
        .cluster_id(dut_cluster_id)
    );

    initial begin
        $readmemh("distances_mock.txt", dist_mem);
        $readmemh("cluster_assignments_reference.txt", expected_mem);

        errors = 0;
        for (i = 0; i < 4; i = i + 1) begin
            dist[0] = dist_mem[i*4 + 0];
            dist[1] = dist_mem[i*4 + 1];
            dist[2] = dist_mem[i*4 + 2];
            dist[3] = dist_mem[i*4 + 3];
            #5; // allow combinational logic to settle

            if (dut_cluster_id === expected_mem[i]) begin
                $display("Pixel %0d: distances=[%0d,%0d,%0d,%0d] -> cluster_id=%0d  PASS",
                          i, dist[0], dist[1], dist[2], dist[3], dut_cluster_id);
            end else begin
                $display("Pixel %0d: distances=[%0d,%0d,%0d,%0d] -> got=%0d expected=%0d  FAIL",
                          i, dist[0], dist[1], dist[2], dist[3], dut_cluster_id, expected_mem[i]);
                errors = errors + 1;
            end
        end

        if (errors == 0)
            $display("\n=== TB_MIN_FINDER: ALL TESTS PASSED ===");
        else
            $display("\n=== TB_MIN_FINDER: %0d TEST(S) FAILED ===", errors);

        $finish;
    end

endmodule
