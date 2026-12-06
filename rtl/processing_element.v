// =============================================================================
// Module: processing_element
// Description:
//   Output-stationary Processing Element (PE) for a systolic array.
//   Performs signed multiply-accumulate: acc <= acc + (a_in * b_in)
//   and forwards a_in -> a_out (right) and b_in -> b_out (down).
//   Supports optional 1-stage multiplier pipeline via PIPE_STAGE parameter.
// =============================================================================
module processing_element #(
    parameter DATA_WIDTH = 16,
    parameter ACC_WIDTH  = 32,
    parameter PIPE_STAGE = 0  // 0 = single-cycle MAC, 1 = pipelined multiplier
)(
    input  wire                         clk,
    input  wire                         rst_n,
    input  wire                         enable,
    input  wire                         clear_acc,
    input  wire signed [DATA_WIDTH-1:0] a_in,
    input  wire signed [DATA_WIDTH-1:0] b_in,
    output reg  signed [DATA_WIDTH-1:0] a_out,
    output reg  signed [DATA_WIDTH-1:0] b_out,
    output reg  signed [ACC_WIDTH-1:0]  acc_out
);

    wire signed [2*DATA_WIDTH-1:0] mult_comb;
    assign mult_comb = a_in * b_in;

    generate
        if (PIPE_STAGE == 0) begin : gen_non_pipelined
            always @(posedge clk or negedge rst_n) begin
                if (!rst_n) begin
                    a_out   <= {DATA_WIDTH{1'b0}};
                    b_out   <= {DATA_WIDTH{1'b0}};
                    acc_out <= {ACC_WIDTH{1'b0}};
                end else if (enable) begin
                    a_out <= a_in;
                    b_out <= b_in;
                    if (clear_acc)
                        acc_out <= {{(ACC_WIDTH-2*DATA_WIDTH){mult_comb[2*DATA_WIDTH-1]}}, mult_comb};
                    else
                        acc_out <= acc_out + {{(ACC_WIDTH-2*DATA_WIDTH){mult_comb[2*DATA_WIDTH-1]}}, mult_comb};
                end
            end
        end else begin : gen_pipelined
            reg signed [2*DATA_WIDTH-1:0] mult_reg;
            reg                           clear_d1;
            reg                           valid_d1;

            always @(posedge clk or negedge rst_n) begin
                if (!rst_n) begin
                    a_out    <= {DATA_WIDTH{1'b0}};
                    b_out    <= {DATA_WIDTH{1'b0}};
                    mult_reg <= {(2*DATA_WIDTH){1'b0}};
                    clear_d1 <= 1'b0;
                    valid_d1 <= 1'b0;
                    acc_out  <= {ACC_WIDTH{1'b0}};
                end else begin
                    if (enable) begin
                        a_out    <= a_in;
                        b_out    <= b_in;
                        mult_reg <= mult_comb;
                        clear_d1 <= clear_acc;
                        valid_d1 <= 1'b1;
                    end else begin
                        valid_d1 <= 1'b0;
                    end

                    if (valid_d1) begin
                        if (clear_d1)
                            acc_out <= {{(ACC_WIDTH-2*DATA_WIDTH){mult_reg[2*DATA_WIDTH-1]}}, mult_reg};
                        else
                            acc_out <= acc_out + {{(ACC_WIDTH-2*DATA_WIDTH){mult_reg[2*DATA_WIDTH-1]}}, mult_reg};
                    end
                end
            end
        end
    endgenerate

endmodule
