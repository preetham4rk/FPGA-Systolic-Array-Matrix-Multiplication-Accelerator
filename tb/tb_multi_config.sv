`timescale 1ns / 1ps

module tb_multi_config;
    reg clk = 0;
    always #5 clk = ~clk;

    // 1) 2x2 PIPE_STAGE=0 with min/max/negative values
    reg rst2 = 0, start2 = 0;
    reg signed [2*2*16-1:0] a2, b2;
    wire signed [2*2*32-1:0] c2;
    wire done2;

    matrix_accelerator_top #(.N(2), .DATA_WIDTH(16), .ACC_WIDTH(32), .PIPE_STAGE(0)) dut_2x2 (
        .clk(clk), .rst_n(rst2), .start(start2), .a_flat(a2), .b_flat(b2), .c_flat(c2), .done(done2)
    );

    // 2) 3x3 PIPE_STAGE=1
    reg rst3 = 0, start3 = 0;
    reg signed [3*3*16-1:0] a3, b3;
    wire signed [3*3*32-1:0] c3;
    wire done3;

    matrix_accelerator_top #(.N(3), .DATA_WIDTH(16), .ACC_WIDTH(32), .PIPE_STAGE(1)) dut_3x3_pipe (
        .clk(clk), .rst_n(rst3), .start(start3), .a_flat(a3), .b_flat(b3), .c_flat(c3), .done(done3)
    );

    // 3) 4x4 PIPE_STAGE=0
    reg rst4 = 0, start4 = 0;
    reg signed [4*4*16-1:0] a4, b4;
    wire signed [4*4*32-1:0] c4;
    wire done4;

    matrix_accelerator_top #(.N(4), .DATA_WIDTH(16), .ACC_WIDTH(32), .PIPE_STAGE(0)) dut_4x4 (
        .clk(clk), .rst_n(rst4), .start(start4), .a_flat(a4), .b_flat(b4), .c_flat(c4), .done(done4)
    );

    initial begin
        // --- Test 2x2 ---
        // A = [[1000, -1000], [32767, -32768]], B = [[2, -1], [3, 4]]
        // C[0][0] = 1000*2 + (-1000)*3 = -1000
        // C[0][1] = 1000*(-1) + (-1000)*4 = -5000
        a2 = {-16'sd32768, 16'sd32767, -16'sd1000, 16'sd1000};
        b2 = {16'sd4, 16'sd3, -16'sd1, 16'sd2};
        #20; rst2 = 1; rst3 = 1; rst4 = 1;

        @(posedge clk); start2 = 1; @(posedge clk); start2 = 0;
        wait(done2); @(posedge clk); #1;
        if ($signed(c2[31:0]) !== -32'sd1000 || $signed(c2[63:32]) !== -32'sd5000)
            $fatal(1, "2x2 failed: got %0d, %0d", $signed(c2[31:0]), $signed(c2[63:32]));
        $display("PASS: 2x2 signed/extreme values verified!");

        // --- Test 3x3 PIPE_STAGE=1 ---
        a3 = {16'sd9, 16'sd8, 16'sd7, 16'sd6, 16'sd5, 16'sd4, 16'sd3, 16'sd2, 16'sd1};
        b3 = {16'sd1, 16'sd2, 16'sd3, 16'sd4, 16'sd5, 16'sd6, 16'sd7, 16'sd8, 16'sd9};
        @(posedge clk); start3 = 1; @(posedge clk); start3 = 0;
        wait(done3); @(posedge clk); #1;
        if ($signed(c3[31:0]) !== 32'sd30 || $signed(c3[287:256]) !== 32'sd90)
            $fatal(1, "3x3 PIPE_STAGE=1 failed: C[0][0]=%0d, C[2][2]=%0d", $signed(c3[31:0]), $signed(c3[287:256]));
        $display("PASS: 3x3 PIPE_STAGE=1 verified!");

        // --- Test 4x4 Identity * Identity ---
        a4 = {16'sd1, 16'sd0, 16'sd0, 16'sd0,
              16'sd0, 16'sd1, 16'sd0, 16'sd0,
              16'sd0, 16'sd0, 16'sd1, 16'sd0,
              16'sd0, 16'sd0, 16'sd0, 16'sd1};
        b4 = a4;
        @(posedge clk); start4 = 1; @(posedge clk); start4 = 0;
        wait(done4); @(posedge clk); #1;
        if ($signed(c4[31:0]) !== 32'sd1 || $signed(c4[511:480]) !== 32'sd1)
            $fatal(1, "4x4 failed!");
        $display("PASS: 4x4 verified!");
        $finish;
    end
endmodule
