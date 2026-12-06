// =============================================================================
// Module: matrix_accelerator_top
// Description:
//   Top-level FPGA Systolic Array Matrix Multiplication Accelerator.
// =============================================================================
module matrix_accelerator_top #(
    parameter N          = 3,
    parameter DATA_WIDTH = 16,
    parameter ACC_WIDTH  = 32,
    parameter PIPE_STAGE = 0
)(
    input  wire                              clk,
    input  wire                              rst_n,
    input  wire                              start,
    input  wire signed [N*N*DATA_WIDTH-1:0]  a_flat,
    input  wire signed [N*N*DATA_WIDTH-1:0]  b_flat,
    output wire signed [N*N*ACC_WIDTH-1:0]   c_flat,
    output wire                              done
);

    localparam CNT_WIDTH = 8;

    wire                             load_en;
    wire                             array_en;
    wire                             clear_acc;
    wire                             capture_en;
    wire [CNT_WIDTH-1:0]             cycle_cnt;
    wire signed [N*N*DATA_WIDTH-1:0] a_buf, b_buf;
    wire signed [N*DATA_WIDTH-1:0]   a_stream, b_stream;
    wire signed [N*N*ACC_WIDTH-1:0]  c_array;

    control_fsm #(
        .N         (N),
        .PIPE_STAGE(PIPE_STAGE),
        .CNT_WIDTH (CNT_WIDTH)
    ) u_fsm (
        .clk       (clk),
        .rst_n     (rst_n),
        .start     (start),
        .load_en   (load_en),
        .array_en  (array_en),
        .clear_acc (clear_acc),
        .capture_en(capture_en),
        .done      (done),
        .cycle_cnt (cycle_cnt)
    );

    input_buffer #(
        .N         (N),
        .DATA_WIDTH(DATA_WIDTH)
    ) u_in_buf (
        .clk    (clk),
        .rst_n  (rst_n),
        .load_en(load_en),
        .a_in   (a_flat),
        .b_in   (b_flat),
        .a_reg  (a_buf),
        .b_reg  (b_buf)
    );

    data_controller #(
        .N         (N),
        .DATA_WIDTH(DATA_WIDTH),
        .CNT_WIDTH (CNT_WIDTH)
    ) u_ctrl (
        .active   (array_en),
        .cycle_cnt(cycle_cnt),
        .a_buf    (a_buf),
        .b_buf    (b_buf),
        .a_stream (a_stream),
        .b_stream (b_stream)
    );

    systolic_array #(
        .N         (N),
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH (ACC_WIDTH),
        .PIPE_STAGE(PIPE_STAGE)
    ) u_array (
        .clk       (clk),
        .rst_n     (rst_n),
        .enable    (array_en),
        .clear_acc (clear_acc),
        .a_in_flat (a_stream),
        .b_in_flat (b_stream),
        .c_out_flat(c_array)
    );

    output_buffer #(
        .N        (N),
        .ACC_WIDTH(ACC_WIDTH)
    ) u_out_buf (
        .clk       (clk),
        .rst_n     (rst_n),
        .capture_en(capture_en),
        .c_in      (c_array),
        .c_out     (c_flat)
    );

endmodule
