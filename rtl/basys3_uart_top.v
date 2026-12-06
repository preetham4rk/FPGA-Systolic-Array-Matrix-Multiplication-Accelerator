// =============================================================================
// Module: basys3_uart_top
// Description:
//   Basys-3 board-level wrapper with UART interface (115200 8N1).
//   Receives 2*N*N bytes for A and B (16-bit sign-extended), runs accelerator,
//   and transmits N*N*4 bytes of 32-bit result C back over UART.
// =============================================================================
module basys3_uart_top #(
    parameter N          = 3,
    parameter DATA_WIDTH = 16,
    parameter ACC_WIDTH  = 32,
    parameter PIPE_STAGE = 1
)(
    input  wire clk,
    input  wire btnC,     // Active-high reset on Basys-3
    input  wire RsRx,     // UART RX
    output wire RsTx,     // UART TX
    output wire led_done  // Status LED
);
    // 2-FF synchronizers for asynchronous external inputs
    reg btnC_sync1, btnC_sync2;
    reg rx_sync1, rx_sync2;
    always @(posedge clk) begin
        btnC_sync1 <= btnC;
        btnC_sync2 <= btnC_sync1;
        rx_sync1   <= RsRx;
        rx_sync2   <= rx_sync1;
    end
    wire rst_n = ~btnC_sync2;

    localparam IN_BYTES  = 2 * N * N;
    localparam OUT_BYTES = N * N * 4;

    wire [7:0] rx_data;
    wire       rx_valid;
    reg        tx_start;
    reg  [7:0] tx_data;
    wire       tx_busy;

    reg  [7:0] rx_buf [0:IN_BYTES-1];
    reg  [5:0] rx_cnt;
    reg  [5:0] tx_cnt;
    reg        accel_start;
    wire       accel_done;

    reg  signed [N*N*DATA_WIDTH-1:0] a_flat;
    reg  signed [N*N*DATA_WIDTH-1:0] b_flat;
    wire signed [N*N*ACC_WIDTH-1:0]  c_flat;

    localparam [1:0] ST_RX   = 2'd0,
                     ST_LOAD = 2'd1,
                     ST_EXEC = 2'd2,
                     ST_TX   = 2'd3;
    reg [1:0] state;

    assign led_done = (state == ST_TX);

    uart_rx u_rx (
        .clk(clk), .rst_n(rst_n), .rx(rx_sync2),
        .rx_data(rx_data), .rx_valid(rx_valid)
    );

    uart_tx u_tx (
        .clk(clk), .rst_n(rst_n), .tx_start(tx_start),
        .tx_data(tx_data), .tx(RsTx), .tx_busy(tx_busy)
    );

    matrix_accelerator_top #(
        .N(N), .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH(ACC_WIDTH), .PIPE_STAGE(PIPE_STAGE)
    ) u_accel (
        .clk(clk), .rst_n(rst_n), .start(accel_start),
        .a_flat(a_flat), .b_flat(b_flat),
        .c_flat(c_flat), .done(accel_done)
    );

    integer k;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= ST_RX;
            rx_cnt      <= 0;
            tx_cnt      <= 0;
            accel_start <= 1'b0;
            tx_start    <= 1'b0;
            tx_data     <= 0;
            a_flat      <= 0;
            b_flat      <= 0;
        end else begin
            accel_start <= 1'b0;
            tx_start    <= 1'b0;

            case (state)
                ST_RX: begin
                    if (rx_valid) begin
                        rx_buf[rx_cnt] <= rx_data;
                        if (rx_cnt == IN_BYTES - 1) begin
                            rx_cnt <= 0;
                            state  <= ST_LOAD;
                        end else begin
                            rx_cnt <= rx_cnt + 1'b1;
                        end
                    end
                end
                ST_LOAD: begin
                    for (k = 0; k < N*N; k = k + 1) begin
                        a_flat[(k*DATA_WIDTH) +: DATA_WIDTH] <= {{(DATA_WIDTH-8){rx_buf[k][7]}}, rx_buf[k]};
                        b_flat[(k*DATA_WIDTH) +: DATA_WIDTH] <= {{(DATA_WIDTH-8){rx_buf[N*N+k][7]}}, rx_buf[N*N+k]};
                    end
                    accel_start <= 1'b1;
                    state       <= ST_EXEC;
                end
                ST_EXEC: begin
                    if (accel_done) begin
                        tx_cnt <= 0;
                        state  <= ST_TX;
                    end
                end
                ST_TX: begin
                    if (!tx_busy && !tx_start) begin
                        tx_data  <= c_flat[(tx_cnt*8) +: 8];
                        tx_start <= 1'b1;
                        if (tx_cnt == OUT_BYTES - 1)
                            state <= ST_RX;
                        else
                            tx_cnt <= tx_cnt + 1'b1;
                    end
                end
            endcase
        end
    end
endmodule
