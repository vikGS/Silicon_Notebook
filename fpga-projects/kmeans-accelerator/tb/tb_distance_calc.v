// tb_distance_calc.v
// Checks distance_calc against the pixel[0] vs all 4 initial centroids case,
// computed independently in Python. If any value mismatches, FAIL.

`timescale 1ns/1ps

module tb_distance_calc;

    reg [7:0] pr, pg, pb;
    reg [7:0] c0r,c0g,c0b, c1r,c1g,c1b, c2r,c2g,c2b, c3r,c3g,c3b;
    wire [11:0] dist0, dist1, dist2, dist3;

    integer errors;

    distance_calc #(.DIST_WIDTH(12)) dut (
        .pr(pr), .pg(pg), .pb(pb),
        .c0r(c0r), .c0g(c0g), .c0b(c0b),
        .c1r(c1r), .c1g(c1g), .c1b(c1b),
        .c2r(c2r), .c2g(c2g), .c2b(c2b),
        .c3r(c3r), .c3g(c3g), .c3b(c3b),
        .dist0(dist0), .dist1(dist1), .dist2(dist2), .dist3(dist3)
    );

    task check(input [11:0] got, input [11:0] exp, input [127:0] label);
        begin
            if (got === exp) begin
                $display("%s: got=%0d expected=%0d  PASS", label, got, exp);
            end else begin
                $display("%s: got=%0d expected=%0d  FAIL", label, got, exp);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        errors = 0;

        // Pixel 4 = (190,25,30) vs the 4 initial centroids
        // centroids: (12,15,8) (190,25,30) (25,210,18) (18,22,195)
        // Python-verified distances: [210, 0, 362, 340]
        pr=190; pg=25; pb=30;
        c0r=12;  c0g=15;  c0b=8;
        c1r=190; c1g=25;  c1b=30;
        c2r=25;  c2g=210; c2b=18;
        c3r=18;  c3g=22;  c3b=195;
        #5;
        check(dist0, 210, "pixel4 vs c0");
        check(dist1, 0,   "pixel4 vs c1");
        check(dist2, 362, "pixel4 vs c2");
        check(dist3, 340, "pixel4 vs c3");

        // Pixel 12 = (18,22,195) vs same centroids
        // Python-verified distances: [200, 340, 372, 0]
        pr=18; pg=22; pb=195;
        #5;
        check(dist0, 200, "pixel12 vs c0");
        check(dist1, 340, "pixel12 vs c1");
        check(dist2, 372, "pixel12 vs c2");
        check(dist3, 0,   "pixel12 vs c3");

        if (errors == 0)
            $display("\n=== TB_DISTANCE_CALC: ALL TESTS PASSED ===");
        else
            $display("\n=== TB_DISTANCE_CALC: %0d TEST(S) FAILED ===", errors);

        $finish;
    end

endmodule
