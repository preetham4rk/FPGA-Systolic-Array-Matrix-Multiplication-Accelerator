`timescale 1ns / 1ps

module tb_randomized;
    reg clk = 0;
    always #5 clk = ~clk;

    // 4x4 Randomized Scoreboard
    reg rst4 = 0, start4 = 0;
    reg signed [4*4*16-1:0] a4, b4;
    wire signed [4*4*32-1:0] c4;
    wire done4;

    matrix_accelerator_top #(.N(4), .DATA_WIDTH(16), .ACC_WIDTH(32), .PIPE_STAGE(1)) dut4 (
        .clk(clk), .rst_n(rst4), .start(start4), .a_flat(a4), .b_flat(b4), .c_flat(c4), .done(done4)
    );

    // 8x8 Systolic Array
    reg rst8 = 0, start8 = 0;
    reg signed [8*8*16-1:0] a8, b8;
    wire signed [8*8*32-1:0] c8;
    wire done8;

    matrix_accelerator_top #(.N(8), .DATA_WIDTH(16), .ACC_WIDTH(32), .PIPE_STAGE(0)) dut8 (
        .clk(clk), .rst_n(rst8), .start(start8), .a_flat(a8), .b_flat(b8), .c_flat(c8), .done(done8)
    );

    integer t, i, j, k, acc_ref;
    integer A4 [0:3][0:3], B4 [0:3][0:3];
    integer seed = 42;

    initial begin
        #20; rst4 = 1; rst8 = 1;

        // 10 randomized 4x4 tests
        for (t = 0; t < 10; t = t + 1) begin
            for (i = 0; i < 4; i = i + 1) begin
                for (j = 0; j < 4; j = j + 1) begin
                    A4[i][j] = ($random(seed) % 200);
                    B4[i][j] = ($random(seed) % 200);
                    a4[((i*4+j)*16) +: 16] = A4[i][j][15:0];
                    b4[((i*4+j)*16) +: 16] = B4[i][j][15:0];
                end
            end
            @(posedge clk); start4 = 1; @(posedge clk); start4 = 0;
            wait(done4); @(posedge clk); #1;

            for (i = 0; i < 4; i = i + 1) begin
                for (j = 0; j < 4; j = j + 1) begin
                    acc_ref = 0;
                    for (k = 0; k < 4; k = k + 1) acc_ref = acc_ref + A4[i][k] * B4[k][j];
                    if ($signed(c4[((i*4+j)*32) +: 32]) !== acc_ref)
                        $fatal(1, "4x4 rand %0d mismatch at [%0d][%0d]", t, i, j);
                end
            end
        end
        $display("PASS: 10 randomized 4x4 PIPE_STAGE=1 matrices verified!");

        // 8x8 Identity * Ones test
        a8 = 0; b8 = 0;
        for (i = 0; i < 8; i = i + 1) begin
            a8[((i*8+i)*16) +: 16] = 16'sd2; // 2 * I_8
            for (j = 0; j < 8; j = j + 1)
                b8[((i*8+j)*16) +: 16] = 16'sd3;
        end
        @(posedge clk); start8 = 1; @(posedge clk); start8 = 0;
        wait(done8); @(posedge clk); #1;
        for (i = 0; i < 64; i = i + 1) begin
            if ($signed(c8[(i*32) +: 32]) !== 32'sd6)
                $fatal(1, "8x8 mismatch at idx %0d: got %0d", i, $signed(c8[(i*32) +: 32]));
        end
        $display("PASS: 8x8 systolic array (64 outputs) verified!");
        $finish;
    end
endmodule
