// =============================================================================
// Module: sequential_mac
// Description:
//   Baseline single-MAC sequential matrix multiplier for N x N matrices.
//   Used in Phase 1 & Phase 4 to benchmark speedup against the systolic array.
// =============================================================================
module sequential_mac #(
    parameter N          = 3,
    parameter DATA_WIDTH = 16,
    parameter ACC_WIDTH  = 32
)(
    input  wire                              clk,
    input  wire                              rst_n,
    input  wire                              start,
    input  wire signed [N*N*DATA_WIDTH-1:0]  a_flat,
    input  wire signed [N*N*DATA_WIDTH-1:0]  b_flat,
    output reg  signed [N*N*ACC_WIDTH-1:0]   c_flat,
    output reg                               done
);

    localparam IDX_W = $clog2(N + 1);

    reg [IDX_W-1:0] i, j, k;
    reg             busy;
    reg signed [ACC_WIDTH-1:0] acc;

    wire signed [DATA_WIDTH-1:0] a_val = a_flat[((i * N + k) * DATA_WIDTH) +: DATA_WIDTH];
    wire signed [DATA_WIDTH-1:0] b_val = b_flat[((k * N + j) * DATA_WIDTH) +: DATA_WIDTH];
    wire signed [2*DATA_WIDTH-1:0] prod = a_val * b_val;
    wire signed [ACC_WIDTH-1:0] next_acc = (k == 0) ?
        {{(ACC_WIDTH-2*DATA_WIDTH){prod[2*DATA_WIDTH-1]}}, prod} :
        (acc + {{(ACC_WIDTH-2*DATA_WIDTH){prod[2*DATA_WIDTH-1]}}, prod});

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            i      <= 0;
            j      <= 0;
            k      <= 0;
            busy   <= 1'b0;
            done   <= 1'b0;
            acc    <= {ACC_WIDTH{1'b0}};
            c_flat <= {(N*N*ACC_WIDTH){1'b0}};
        end else begin
            done <= 1'b0;
            if (start && !busy) begin
                busy <= 1'b1;
                i    <= 0;
                j    <= 0;
                k    <= 0;
                acc  <= {ACC_WIDTH{1'b0}};
            end else if (busy) begin
                acc <= next_acc;
                if (k == N - 1) begin
                    c_flat[((i * N + j) * ACC_WIDTH) +: ACC_WIDTH] <= next_acc;
                    k <= 0;
                    if (j == N - 1) begin
                        j <= 0;
                        if (i == N - 1) begin
                            busy <= 1'b0;
                            done <= 1'b1;
                        end else begin
                            i <= i + 1'b1;
                        end
                    end else begin
                        j <= j + 1'b1;
                    end
                end else begin
                    k <= k + 1'b1;
                end
            end
        end
    end

endmodule
