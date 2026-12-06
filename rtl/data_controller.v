// =============================================================================
// Module: data_controller
// Description:
//   Generates skewed row/column streams for A and B from buffered matrices
//   based on the current compute cycle index.
// =============================================================================
module data_controller #(
    parameter N          = 3,
    parameter DATA_WIDTH = 16,
    parameter CNT_WIDTH  = 8
)(
    input  wire                              active,
    input  wire [CNT_WIDTH-1:0]              cycle_cnt,
    input  wire signed [N*N*DATA_WIDTH-1:0]  a_buf,
    input  wire signed [N*N*DATA_WIDTH-1:0]  b_buf,
    output reg  signed [N*DATA_WIDTH-1:0]    a_stream,
    output reg  signed [N*DATA_WIDTH-1:0]    b_stream
);

    integer r, c;
    integer k_a, k_b;

    always @(*) begin
        a_stream = {(N*DATA_WIDTH){1'b0}};
        b_stream = {(N*DATA_WIDTH){1'b0}};

        if (active) begin
            for (r = 0; r < N; r = r + 1) begin
                k_a = cycle_cnt - r;
                if (k_a >= 0 && k_a < N)
                    a_stream[(r*DATA_WIDTH) +: DATA_WIDTH] = a_buf[((r*N + k_a)*DATA_WIDTH) +: DATA_WIDTH];
            end

            for (c = 0; c < N; c = c + 1) begin
                k_b = cycle_cnt - c;
                if (k_b >= 0 && k_b < N)
                    b_stream[(c*DATA_WIDTH) +: DATA_WIDTH] = b_buf[((k_b*N + c)*DATA_WIDTH) +: DATA_WIDTH];
            end
        end
    end

endmodule
