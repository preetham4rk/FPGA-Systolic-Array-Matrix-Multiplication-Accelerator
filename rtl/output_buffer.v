// =============================================================================
// Module: output_buffer
// Description:
//   Captures and holds the N x N output matrix C when capture_en is asserted.
// =============================================================================
module output_buffer #(
    parameter N         = 3,
    parameter ACC_WIDTH = 32
)(
    input  wire                             clk,
    input  wire                             rst_n,
    input  wire                             capture_en,
    input  wire signed [N*N*ACC_WIDTH-1:0]  c_in,
    output reg  signed [N*N*ACC_WIDTH-1:0]  c_out
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            c_out <= {(N*N*ACC_WIDTH){1'b0}};
        else if (capture_en)
            c_out <= c_in;
    end

endmodule
