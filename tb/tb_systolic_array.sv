`timescale 1ns / 1ps

module tb_systolic_array;
    localparam N          = 3;
    localparam DATA_WIDTH = 16;
    localparam ACC_WIDTH  = 32;

    reg                            clk;
    reg                            rst_n;
    reg                            enable;
    reg                            clear_acc;
    reg  signed [N*DATA_WIDTH-1:0] a_in_flat;
    reg  signed [N*DATA_WIDTH-1:0] b_in_flat;
    wire signed [N*N*ACC_WIDTH-1:0] c_out_flat;

    systolic_array #(
        .N         (N),
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH (ACC_WIDTH),
        .PIPE_STAGE(0)
    ) dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .enable    (enable),
        .clear_acc (clear_acc),
        .a_in_flat (a_in_flat),
        .b_in_flat (b_in_flat),
        .c_out_flat(c_out_flat)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    // Test matrices:
    // A = [[1,2,3],[4,5,6],[7,8,9]]
    // B = [[9,8,7],[6,5,4],[3,2,1]]
    // Expected C = [[30,24,18],[84,69,54],[138,114,90]]
    integer A [0:2][0:2];
    integer B [0:2][0:2];
    integer EXP [0:2][0:2];
    integer t, r, c, got;

    initial begin
        A[0][0]=1; A[0][1]=2; A[0][2]=3;
        A[1][0]=4; A[1][1]=5; A[1][2]=6;
        A[2][0]=7; A[2][1]=8; A[2][2]=9;

        B[0][0]=9; B[0][1]=8; B[0][2]=7;
        B[1][0]=6; B[1][1]=5; B[1][2]=4;
        B[2][0]=3; B[2][1]=2; B[2][2]=1;

        EXP[0][0]=30;  EXP[0][1]=24;  EXP[0][2]=18;
        EXP[1][0]=84;  EXP[1][1]=69;  EXP[1][2]=54;
        EXP[2][0]=138; EXP[2][1]=114; EXP[2][2]=90;

        rst_n = 0; enable = 0; clear_acc = 0;
        a_in_flat = 0; b_in_flat = 0;
        #20;
        rst_n = 1;
        enable = 1;

        // Skewed feeding over 3*N - 2 = 7 cycles
        for (t = 0; t < 3*N - 2; t = t + 1) begin
            for (r = 0; r < N; r = r + 1) begin
                if (t >= r && (t - r) < N)
                    a_in_flat[(r*DATA_WIDTH) +: DATA_WIDTH] = A[r][t - r];
                else
                    a_in_flat[(r*DATA_WIDTH) +: DATA_WIDTH] = 0;
            end
            for (c = 0; c < N; c = c + 1) begin
                if (t >= c && (t - c) < N)
                    b_in_flat[(c*DATA_WIDTH) +: DATA_WIDTH] = B[t - c][c];
                else
                    b_in_flat[(c*DATA_WIDTH) +: DATA_WIDTH] = 0;
            end
            @(posedge clk);
        end

        #1;
        for (r = 0; r < N; r = r + 1) begin
            for (c = 0; c < N; c = c + 1) begin
                got = $signed(c_out_flat[((r*N + c)*ACC_WIDTH) +: ACC_WIDTH]);
                if (got !== EXP[r][c])
                    $fatal(1, "Mismatch at C[%0d][%0d]: got %0d, expected %0d", r, c, got, EXP[r][c]);
            end
        end

        $display("PASS: tb_systolic_array 3x3 matrix multiplication verified!");
        $finish;
    end
endmodule
