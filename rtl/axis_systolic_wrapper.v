// =============================================================================
// Module: axis_systolic_wrapper
// Description:
//   AXI4-Stream Wrapper for matrix_accelerator_top (DMA-ready for large matrices).
//   Receives 2*N*N 32-bit words (A then B) on S_AXIS, computes C = A x B,
//   and streams N*N 32-bit words on M_AXIS with TLAST on the final word.
// =============================================================================
module axis_systolic_wrapper #(
    parameter N          = 3,
    parameter DATA_WIDTH = 16,
    parameter ACC_WIDTH  = 32,
    parameter PIPE_STAGE = 1
)(
    input  wire        aclk,
    input  wire        aresetn,
    // AXI4-Stream Slave (Input A & B)
    input  wire [31:0] s_axis_tdata,
    input  wire        s_axis_tvalid,
    output wire        s_axis_tready,
    input  wire        s_axis_tlast,
    // AXI4-Stream Master (Output C)
    output wire [31:0] m_axis_tdata,
    output wire        m_axis_tvalid,
    input  wire        m_axis_tready,
    output wire        m_axis_tlast,
    output reg         err_tlast
);

    localparam NUM_ELEMS = N * N;
    localparam IN_WORDS  = 2 * NUM_ELEMS;

    localparam [1:0] ST_RX   = 2'd0,
                     ST_EXEC = 2'd1,
                     ST_TX   = 2'd2;

    reg [1:0]  state;
    reg [15:0] rx_cnt;
    reg [15:0] tx_cnt;
    reg        accel_start;
    wire       accel_done;

    reg  signed [NUM_ELEMS*DATA_WIDTH-1:0] a_flat;
    reg  signed [NUM_ELEMS*DATA_WIDTH-1:0] b_flat;
    wire signed [NUM_ELEMS*ACC_WIDTH-1:0]  c_flat;

    assign s_axis_tready = (state == ST_RX);
    assign m_axis_tvalid = (state == ST_TX);
    assign m_axis_tdata  = c_flat[(tx_cnt * ACC_WIDTH) +: 32];
    assign m_axis_tlast  = (state == ST_TX) && (tx_cnt == NUM_ELEMS - 1);

    matrix_accelerator_top #(
        .N(N), .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH(ACC_WIDTH), .PIPE_STAGE(PIPE_STAGE)
    ) u_accel (
        .clk   (aclk),
        .rst_n (aresetn),
        .start (accel_start),
        .a_flat(a_flat),
        .b_flat(b_flat),
        .c_flat(c_flat),
        .done  (accel_done)
    );

    always @(posedge aclk or negedge aresetn) begin
        if (!aresetn) begin
            state       <= ST_RX;
            rx_cnt      <= 0;
            tx_cnt      <= 0;
            accel_start <= 1'b0;
            a_flat      <= 0;
            b_flat      <= 0;
            err_tlast   <= 1'b0;
        end else begin
            accel_start <= 1'b0;
            err_tlast   <= 1'b0;

            case (state)
                ST_RX: begin
                    if (s_axis_tvalid && s_axis_tready) begin
                        if (rx_cnt < NUM_ELEMS)
                            a_flat[(rx_cnt * DATA_WIDTH) +: DATA_WIDTH] <= s_axis_tdata[DATA_WIDTH-1:0];
                        else
                            b_flat[((rx_cnt - NUM_ELEMS) * DATA_WIDTH) +: DATA_WIDTH] <= s_axis_tdata[DATA_WIDTH-1:0];

                        if (rx_cnt == IN_WORDS - 1) begin
                            rx_cnt <= 0;
                            if (s_axis_tlast) begin
                                accel_start <= 1'b1;
                                state       <= ST_EXEC;
                            end else begin
                                err_tlast <= 1'b1; // Missing TLAST on final word
                            end
                        end else if (s_axis_tlast) begin
                            rx_cnt    <= 0;
                            err_tlast <= 1'b1; // Premature TLAST
                        end else begin
                            rx_cnt <= rx_cnt + 1'b1;
                        end
                    end
                end

                ST_EXEC: begin
                    if (accel_done) begin
                        tx_cnt <= 0;
                        state  <= ST_TX;
                    end
                end

                ST_TX: begin
                    if (m_axis_tvalid && m_axis_tready) begin
                        if (tx_cnt == NUM_ELEMS - 1)
                            state <= ST_RX;
                        else
                            tx_cnt <= tx_cnt + 1'b1;
                    end
                end
            endcase
        end
    end

endmodule
