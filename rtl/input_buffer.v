// =============================================================================
// Module: input_buffer
// Description:
//   Stores flattened N x N input matrices A and B when load_en is high.
// =============================================================================
module input_buffer #(
    parameter N          = 3,
    parameter DATA_WIDTH = 16
)(
    input  wire                              clk,
    input  wire                              rst_n,
    input  wire                              load_en,
    input  wire signed [N*N*DATA_WIDTH-1:0]  a_in,
    input  wire signed [N*N*DATA_WIDTH-1:0]  b_in,
    output reg  signed [N*N*DATA_WIDTH-1:0]  a_reg,
    output reg  signed [N*N*DATA_WIDTH-1:0]  b_reg
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            a_reg <= {(N*N*DATA_WIDTH){1'b0}};
            b_reg <= {(N*N*DATA_WIDTH){1'b0}};
        end else if (load_en) begin
            a_reg <= a_in;
            b_reg <= b_in;
        end
    end

endmodule
