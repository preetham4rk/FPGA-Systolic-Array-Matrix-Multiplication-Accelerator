// =============================================================================
// Module: systolic_array
// Description:
//   Parameterized N x N Output-Stationary Systolic Array for Matrix Multiplication.
//   - a_in_flat: N signed elements entering the left edge (row 0..N-1)
//   - b_in_flat: N signed elements entering the top edge (col 0..N-1)
//   - c_out_flat: N x N signed accumulated results C[i][j]
// =============================================================================
module systolic_array #(
    parameter N          = 3,
    parameter DATA_WIDTH = 16,
    parameter ACC_WIDTH  = 32,
    parameter PIPE_STAGE = 0
)(
    input  wire                              clk,
    input  wire                              rst_n,
    input  wire                              enable,
    input  wire                              clear_acc,
    input  wire signed [N*DATA_WIDTH-1:0]    a_in_flat,
    input  wire signed [N*DATA_WIDTH-1:0]    b_in_flat,
    output wire signed [N*N*ACC_WIDTH-1:0]   c_out_flat
);

    // Internal interconnect wires:
    // a_wire[row][col] -> col goes 0..N (0 is left input, N is right boundary)
    // b_wire[row][col] -> row goes 0..N (0 is top input, N is bottom boundary)
    wire signed [DATA_WIDTH-1:0] a_wire [0:N-1][0:N];
    wire signed [DATA_WIDTH-1:0] b_wire [0:N][0:N-1];

    genvar i, j;
    generate
        for (i = 0; i < N; i = i + 1) begin : gen_row_in
            assign a_wire[i][0] = a_in_flat[(i*DATA_WIDTH) +: DATA_WIDTH];
        end
        for (j = 0; j < N; j = j + 1) begin : gen_col_in
            assign b_wire[0][j] = b_in_flat[(j*DATA_WIDTH) +: DATA_WIDTH];
        end

        for (i = 0; i < N; i = i + 1) begin : gen_rows
            for (j = 0; j < N; j = j + 1) begin : gen_cols
                wire signed [ACC_WIDTH-1:0] pe_acc;

                processing_element #(
                    .DATA_WIDTH(DATA_WIDTH),
                    .ACC_WIDTH (ACC_WIDTH),
                    .PIPE_STAGE(PIPE_STAGE)
                ) u_pe (
                    .clk      (clk),
                    .rst_n    (rst_n),
                    .enable   (enable),
                    .clear_acc(clear_acc),
                    .a_in     (a_wire[i][j]),
                    .b_in     (b_wire[i][j]),
                    .a_out    (a_wire[i][j+1]),
                    .b_out    (b_wire[i+1][j]),
                    .acc_out  (pe_acc)
                );

                assign c_out_flat[((i*N + j)*ACC_WIDTH) +: ACC_WIDTH] = pe_acc;
            end
        end
    endgenerate

endmodule
