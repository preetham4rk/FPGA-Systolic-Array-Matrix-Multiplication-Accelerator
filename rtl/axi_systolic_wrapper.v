// =============================================================================
// Module: axi_systolic_wrapper
// Description:
//   Protocol-compliant AXI4-Lite Slave Wrapper for matrix_accelerator_top.
//   Supports independent AW/W channel handshakes, WSTRB byte enables, and
//   proper BVALID/RVALID response handling.
// =============================================================================
module axi_systolic_wrapper #(
    parameter N          = 3,
    parameter DATA_WIDTH = 16,
    parameter ACC_WIDTH  = 32,
    parameter PIPE_STAGE = 1,
    parameter ADDR_WIDTH = 8
)(
    input  wire                  s_axi_aclk,
    input  wire                  s_axi_aresetn,
    // Write Address Channel
    input  wire [ADDR_WIDTH-1:0] s_axi_awaddr,
    input  wire                  s_axi_awvalid,
    output reg                   s_axi_awready,
    // Write Data Channel
    input  wire [31:0]           s_axi_wdata,
    input  wire [3:0]            s_axi_wstrb,
    input  wire                  s_axi_wvalid,
    output reg                   s_axi_wready,
    // Write Response Channel
    output reg  [1:0]            s_axi_bresp,
    output reg                   s_axi_bvalid,
    input  wire                  s_axi_bready,
    // Read Address Channel
    input  wire [ADDR_WIDTH-1:0] s_axi_araddr,
    input  wire                  s_axi_arvalid,
    output reg                   s_axi_arready,
    // Read Data Channel
    output reg  [31:0]           s_axi_rdata,
    output reg  [1:0]            s_axi_rresp,
    output reg                   s_axi_rvalid,
    input  wire                  s_axi_rready
);

    localparam NUM_ELEMS = N * N;

    reg                              accel_start;
    wire                             accel_done;
    reg  signed [NUM_ELEMS*DATA_WIDTH-1:0] a_flat;
    reg  signed [NUM_ELEMS*DATA_WIDTH-1:0] b_flat;
    wire signed [NUM_ELEMS*ACC_WIDTH-1:0]  c_flat;
    reg                              done_latch;

    // Independent AW & W holding registers
    reg                  aw_latched;
    reg                  w_latched;
    reg [ADDR_WIDTH-1:0] awaddr_reg;
    reg [31:0]           wdata_reg;
    reg [3:0]            wstrb_reg;

    matrix_accelerator_top #(
        .N(N), .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH(ACC_WIDTH), .PIPE_STAGE(PIPE_STAGE)
    ) u_accel (
        .clk   (s_axi_aclk),
        .rst_n (s_axi_aresetn),
        .start (accel_start),
        .a_flat(a_flat),
        .b_flat(b_flat),
        .c_flat(c_flat),
        .done  (accel_done)
    );

    wire [5:0] wr_word = awaddr_reg[7:2];
    wire [5:0] rd_word = s_axi_araddr[7:2];

    always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (!s_axi_aresetn) begin
            s_axi_awready <= 1'b0;
            s_axi_wready  <= 1'b0;
            s_axi_bvalid  <= 1'b0;
            s_axi_bresp   <= 2'b00;
            s_axi_arready <= 1'b0;
            s_axi_rvalid  <= 1'b0;
            s_axi_rresp   <= 2'b00;
            s_axi_rdata   <= 32'd0;
            aw_latched    <= 1'b0;
            w_latched     <= 1'b0;
            awaddr_reg    <= 0;
            wdata_reg     <= 0;
            wstrb_reg     <= 0;
            accel_start   <= 1'b0;
            done_latch    <= 1'b0;
            a_flat        <= {(NUM_ELEMS*DATA_WIDTH){1'b0}};
            b_flat        <= {(NUM_ELEMS*DATA_WIDTH){1'b0}};
        end else begin
            accel_start <= 1'b0;
            if (accel_done) done_latch <= 1'b1;

            // Independent AW handshake: capture only on VALID && READY
            if (s_axi_awvalid && s_axi_awready) begin
                s_axi_awready <= 1'b0;
                awaddr_reg    <= s_axi_awaddr;
                aw_latched    <= 1'b1;
            end else if (!aw_latched && !s_axi_bvalid) begin
                s_axi_awready <= 1'b1;
            end else begin
                s_axi_awready <= 1'b0;
            end

            // Independent W handshake: capture only on VALID && READY
            if (s_axi_wvalid && s_axi_wready) begin
                s_axi_wready <= 1'b0;
                wdata_reg    <= s_axi_wdata;
                wstrb_reg    <= s_axi_wstrb;
                w_latched    <= 1'b1;
            end else if (!w_latched && !s_axi_bvalid) begin
                s_axi_wready <= 1'b1;
            end else begin
                s_axi_wready <= 1'b0;
            end

            // Execute write once both AW and W are latched
            if (aw_latched && w_latched && !s_axi_bvalid) begin
                aw_latched   <= 1'b0;
                w_latched    <= 1'b0;
                s_axi_bvalid <= 1'b1;
                s_axi_bresp  <= (wr_word <= 2*NUM_ELEMS) ? 2'b00 : 2'b10; // OKAY or SLVERR

                if (wr_word == 6'd0) begin
                    if (wstrb_reg[0] && wdata_reg[0]) begin
                        accel_start <= 1'b1;
                        done_latch  <= 1'b0;
                    end
                end else if (wr_word >= 6'd1 && wr_word <= NUM_ELEMS) begin
                    if (wstrb_reg[0]) a_flat[((wr_word - 1)*DATA_WIDTH) +: 8]     <= wdata_reg[7:0];
                    if (wstrb_reg[1]) a_flat[((wr_word - 1)*DATA_WIDTH + 8) +: 8] <= wdata_reg[15:8];
                end else if (wr_word > NUM_ELEMS && wr_word <= 2*NUM_ELEMS) begin
                    if (wstrb_reg[0]) b_flat[((wr_word - 1 - NUM_ELEMS)*DATA_WIDTH) +: 8]     <= wdata_reg[7:0];
                    if (wstrb_reg[1]) b_flat[((wr_word - 1 - NUM_ELEMS)*DATA_WIDTH + 8) +: 8] <= wdata_reg[15:8];
                end
            end else if (s_axi_bvalid && s_axi_bready) begin
                s_axi_bvalid <= 1'b0;
            end

            // Read handshake: capture only on ARVALID && ARREADY
            if (s_axi_arvalid && s_axi_arready) begin
                s_axi_arready <= 1'b0;
                s_axi_rvalid  <= 1'b1;
                s_axi_rresp   <= (rd_word <= 3*NUM_ELEMS) ? 2'b00 : 2'b10; // OKAY or SLVERR

                if (rd_word == 6'd0) begin
                    s_axi_rdata <= {30'd0, done_latch, 1'b0};
                end else if (rd_word > 2*NUM_ELEMS && rd_word <= 3*NUM_ELEMS) begin
                    s_axi_rdata <= c_flat[((rd_word - 1 - 2*NUM_ELEMS)*ACC_WIDTH) +: ACC_WIDTH];
                end else begin
                    s_axi_rdata <= 32'd0;
                end
            end else begin
                if (s_axi_rvalid && s_axi_rready)
                    s_axi_rvalid <= 1'b0;
                if (!s_axi_rvalid)
                    s_axi_arready <= 1'b1;
            end
        end
    end

endmodule
