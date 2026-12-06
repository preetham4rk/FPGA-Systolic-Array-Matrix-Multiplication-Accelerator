`timescale 1ns / 1ps

module tb_pe;
    localparam DATA_WIDTH = 16;
    localparam ACC_WIDTH  = 32;

    reg                         clk;
    reg                         rst_n;
    reg                         enable;
    reg                         clear_acc;
    reg  signed [DATA_WIDTH-1:0] a_in;
    reg  signed [DATA_WIDTH-1:0] b_in;
    wire signed [DATA_WIDTH-1:0] a_out;
    wire signed [DATA_WIDTH-1:0] b_out;
    wire signed [ACC_WIDTH-1:0]  acc_out;

    processing_element #(
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH (ACC_WIDTH),
        .PIPE_STAGE(0)
    ) dut (
        .clk      (clk),
        .rst_n    (rst_n),
        .enable   (enable),
        .clear_acc(clear_acc),
        .a_in     (a_in),
        .b_in     (b_in),
        .a_out    (a_out),
        .b_out    (b_out),
        .acc_out  (acc_out)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        rst_n = 0; enable = 0; clear_acc = 0; a_in = 0; b_in = 0;
        #20;
        rst_n = 1;
        enable = 1;

        // Cycle 1: 3 * 4 = 12 (clear_acc=1)
        clear_acc = 1; a_in = 16'sd3; b_in = 16'sd4;
        @(posedge clk); #1;
        if (acc_out !== 32'sd12) $fatal(1, "PE test 1 failed: got %0d, expected 12", acc_out);

        // Cycle 2: 12 + (5 * -2) = 2
        clear_acc = 0; a_in = 16'sd5; b_in = -16'sd2;
        @(posedge clk); #1;
        if (acc_out !== 32'sd2) $fatal(1, "PE test 2 failed: got %0d, expected 2", acc_out);

        // Cycle 3: enable=0 should hold state
        enable = 0; a_in = 16'sd100; b_in = 16'sd100;
        @(posedge clk); #1;
        if (acc_out !== 32'sd2) $fatal(1, "PE enable-hold failed: got %0d, expected 2", acc_out);

        $display("PASS: tb_pe all checks passed!");
        $finish;
    end
endmodule
