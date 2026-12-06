`timescale 1ns / 1ps

module tb_bench;
    reg clk = 0;
    always #5 clk = ~clk;

    reg rst_n = 0, start_seq = 0, start_p0 = 0, start_p1 = 0;
    reg signed [3*3*16-1:0] a, b;
    wire signed [3*3*32-1:0] c_seq, c_p0, c_p1;
    wire done_seq, done_p0, done_p1;

    sequential_mac #(.N(3), .DATA_WIDTH(16), .ACC_WIDTH(32)) u_seq (
        .clk(clk), .rst_n(rst_n), .start(start_seq), .a_flat(a), .b_flat(b), .c_flat(c_seq), .done(done_seq)
    );
    matrix_accelerator_top #(.N(3), .DATA_WIDTH(16), .ACC_WIDTH(32), .PIPE_STAGE(0)) u_p0 (
        .clk(clk), .rst_n(rst_n), .start(start_p0), .a_flat(a), .b_flat(b), .c_flat(c_p0), .done(done_p0)
    );
    matrix_accelerator_top #(.N(3), .DATA_WIDTH(16), .ACC_WIDTH(32), .PIPE_STAGE(1)) u_p1 (
        .clk(clk), .rst_n(rst_n), .start(start_p1), .a_flat(a), .b_flat(b), .c_flat(c_p1), .done(done_p1)
    );

    integer cyc_seq = 0, cyc_p0 = 0, cyc_p1 = 0;

    initial begin
        a = {16'sd9, 16'sd8, 16'sd7, 16'sd6, 16'sd5, 16'sd4, 16'sd3, 16'sd2, 16'sd1};
        b = {16'sd1, 16'sd2, 16'sd3, 16'sd4, 16'sd5, 16'sd6, 16'sd7, 16'sd8, 16'sd9};
        #20; rst_n = 1;

        // Measure sequential_mac
        @(posedge clk); start_seq = 1; @(posedge clk); start_seq = 0;
        while (!done_seq) begin @(posedge clk); cyc_seq = cyc_seq + 1; end

        // Measure systolic PIPE=0
        @(posedge clk); start_p0 = 1; @(posedge clk); start_p0 = 0;
        while (!done_p0) begin @(posedge clk); cyc_p0 = cyc_p0 + 1; end

        // Measure systolic PIPE=1
        @(posedge clk); start_p1 = 1; @(posedge clk); start_p1 = 0;
        while (!done_p1) begin @(posedge clk); cyc_p1 = cyc_p1 + 1; end

        @(posedge clk); #1;
        if (c_seq !== c_p0 || c_seq !== c_p1)
            $fatal(1, "Output mismatch between sequential_mac, systolic_p0, and systolic_p1!");

        $display("MEASURED CYCLES (3x3): sequential_mac=%0d, systolic_p0=%0d, systolic_p1=%0d (all 9 outputs match!)", cyc_seq, cyc_p0, cyc_p1);
        $finish;
    end
endmodule
