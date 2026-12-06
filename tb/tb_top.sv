`timescale 1ns / 1ps

module tb_top;
    localparam N          = 3;
    localparam DATA_WIDTH = 16;
    localparam ACC_WIDTH  = 32;

    reg                              clk;
    reg                              rst_n;
    reg                              start;
    reg  signed [N*N*DATA_WIDTH-1:0] a_flat;
    reg  signed [N*N*DATA_WIDTH-1:0] b_flat;
    wire signed [N*N*ACC_WIDTH-1:0]  c_flat;
    wire                             done;

    matrix_accelerator_top #(
        .N         (N),
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH (ACC_WIDTH),
        .PIPE_STAGE(0)
    ) dut (
        .clk   (clk),
        .rst_n (rst_n),
        .start (start),
        .a_flat(a_flat),
        .b_flat(b_flat),
        .c_flat(c_flat),
        .done  (done)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    integer r, c, got;
    integer EXP [0:2][0:2];

    initial begin
        rst_n = 0; start = 0; a_flat = 0; b_flat = 0;
        #20;
        rst_n = 1;

        // Load A = [[1,2,3],[4,5,6],[7,8,9]], B = [[9,8,7],[6,5,4],[3,2,1]]
        a_flat = {16'sd9, 16'sd8, 16'sd7, 16'sd6, 16'sd5, 16'sd4, 16'sd3, 16'sd2, 16'sd1};
        b_flat = {16'sd1, 16'sd2, 16'sd3, 16'sd4, 16'sd5, 16'sd6, 16'sd7, 16'sd8, 16'sd9};

        EXP[0][0]=30;  EXP[0][1]=24;  EXP[0][2]=18;
        EXP[1][0]=84;  EXP[1][1]=69;  EXP[1][2]=54;
        EXP[2][0]=138; EXP[2][1]=114; EXP[2][2]=90;

        @(posedge clk);
        start = 1;
        @(posedge clk);
        start = 0;

        wait(done == 1'b1);
        @(posedge clk); #1;

        for (r = 0; r < N; r = r + 1) begin
            for (c = 0; c < N; c = c + 1) begin
                got = $signed(c_flat[((r*N + c)*ACC_WIDTH) +: ACC_WIDTH]);
                if (got !== EXP[r][c])
                    $fatal(1, "Top mismatch at C[%0d][%0d]: got %0d, expected %0d", r, c, got, EXP[r][c]);
            end
        end

        $display("PASS: tb_top run 1 (positive) verified!");

        // Back-to-back run 2 WITHOUT reset (testing clear_acc + negative numbers)
        // A = [[-1,2,0],[0,1,-2],[3,0,1]], B = [[2,0,1],[1,-1,0],[0,2,3]]
        // Expected C = [[0,-2,-1],[1,-5,-6],[6,2,6]]
        a_flat = {16'sd1, 16'sd0, 16'sd3, -16'sd2, 16'sd1, 16'sd0, 16'sd0, 16'sd2, -16'sd1};
        b_flat = {16'sd3, 16'sd2, 16'sd0, 16'sd0, -16'sd1, 16'sd1, 16'sd1, 16'sd0, 16'sd2};

        EXP[0][0]=0;  EXP[0][1]=-2; EXP[0][2]=-1;
        EXP[1][0]=1;  EXP[1][1]=-5; EXP[1][2]=-6;
        EXP[2][0]=6;  EXP[2][1]=2;  EXP[2][2]=6;

        @(posedge clk);
        start = 1;
        @(posedge clk);
        start = 0;

        wait(done == 1'b1);
        @(posedge clk); #1;

        for (r = 0; r < N; r = r + 1) begin
            for (c = 0; c < N; c = c + 1) begin
                got = $signed(c_flat[((r*N + c)*ACC_WIDTH) +: ACC_WIDTH]);
                if (got !== EXP[r][c])
                    $fatal(1, "Top run 2 mismatch at C[%0d][%0d]: got %0d, expected %0d", r, c, got, EXP[r][c]);
            end
        end

        $display("PASS: tb_top back-to-back signed run 2 verified!");
        $finish;
    end
endmodule
