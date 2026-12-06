`timescale 1ns / 1ps

module tb_axi;
    reg clk = 0;
    always #5 clk = ~clk;

    reg rst_n = 0;
    reg [7:0] awaddr = 0; reg awvalid = 0; wire awready;
    reg [31:0] wdata = 0; reg [3:0] wstrb = 0; reg wvalid = 0; wire wready;
    wire [1:0] bresp; wire bvalid; reg bready = 1;
    reg [7:0] araddr = 0; reg arvalid = 0; wire arready;
    wire [31:0] rdata; wire [1:0] rresp; wire rvalid; reg rready = 1;

    axi_systolic_wrapper #(.N(2), .DATA_WIDTH(16), .ACC_WIDTH(32), .PIPE_STAGE(0)) dut_axi (
        .s_axi_aclk(clk), .s_axi_aresetn(rst_n),
        .s_axi_awaddr(awaddr), .s_axi_awvalid(awvalid), .s_axi_awready(awready),
        .s_axi_wdata(wdata), .s_axi_wstrb(wstrb), .s_axi_wvalid(wvalid), .s_axi_wready(wready),
        .s_axi_bresp(bresp), .s_axi_bvalid(bvalid), .s_axi_bready(bready),
        .s_axi_araddr(araddr), .s_axi_arvalid(arvalid), .s_axi_arready(arready),
        .s_axi_rdata(rdata), .s_axi_rresp(rresp), .s_axi_rvalid(rvalid), .s_axi_rready(rready)
    );

    // Independent AW then W write task
    task axi_write_aw_first(input [7:0] addr, input [31:0] data, input [3:0] strb);
        begin
            @(posedge clk);
            awaddr <= addr; awvalid <= 1;
            @(posedge clk);
            while (!awready) @(posedge clk);
            awvalid <= 0;
            wdata <= data; wstrb <= strb; wvalid <= 1;
            @(posedge clk);
            while (!wready) @(posedge clk);
            wvalid <= 0;
            while (!bvalid) @(posedge clk);
            @(posedge clk);
        end
    endtask

    // W-first write task
    task axi_write_w_first(input [7:0] addr, input [31:0] data, input [3:0] strb);
        begin
            @(posedge clk);
            wdata <= data; wstrb <= strb; wvalid <= 1;
            @(posedge clk);
            while (!wready) @(posedge clk);
            wvalid <= 0;
            awaddr <= addr; awvalid <= 1;
            @(posedge clk);
            while (!awready) @(posedge clk);
            awvalid <= 0;
            while (!bvalid) @(posedge clk);
            @(posedge clk);
        end
    endtask

    initial begin
        #20; rst_n = 1;
        // A = [[1, 2], [3, 4]], B = [[5, 6], [7, 8]] -> C = [[19, 22], [43, 50]]
        axi_write_aw_first(8'h04, 32'd1, 4'hF);
        axi_write_w_first (8'h08, 32'd2, 4'hF);
        axi_write_aw_first(8'h0C, 32'd3, 4'hF);
        axi_write_w_first (8'h10, 32'd4, 4'hF);
        axi_write_aw_first(8'h14, 32'd5, 4'hF);
        axi_write_w_first (8'h18, 32'd6, 4'hF);
        axi_write_aw_first(8'h1C, 32'd7, 4'hF);
        axi_write_w_first (8'h20, 32'd8, 4'hF);
        axi_write_aw_first(8'h00, 32'd1, 4'h1); // start

        repeat(20) @(posedge clk);
        // Check all 4 outputs with RREADY=0 backpressure on C[0][0]
        rready <= 0;
        araddr <= 8'h24; arvalid <= 1; @(posedge clk);
        while (!arready) @(posedge clk);
        arvalid <= 0;
        while (!rvalid) @(posedge clk);
        repeat(3) @(posedge clk); // Hold RREADY=0; RVALID & RDATA must stay stable
        if (!rvalid || rdata !== 32'd19) $fatal(1, "RREADY=0 backpressure failed!");
        rready <= 1; @(posedge clk);

        araddr <= 8'h28; arvalid <= 1; @(posedge clk); while (!(arvalid && arready)) @(posedge clk); arvalid <= 0;
        while (!rvalid) @(posedge clk);
        if (rdata !== 32'd22) $fatal(1, "C[0][1] failed: %0d", rdata);
        araddr <= 8'h2C; arvalid <= 1; @(posedge clk); while (!(arvalid && arready)) @(posedge clk); arvalid <= 0;
        while (!rvalid) @(posedge clk);
        if (rdata !== 32'd43) $fatal(1, "C[1][0] failed: %0d", rdata);
        araddr <= 8'h30; arvalid <= 1; @(posedge clk); while (!(arvalid && arready)) @(posedge clk); arvalid <= 0;
        while (!rvalid) @(posedge clk);
        if (rdata !== 32'd50) $fatal(1, "C[1][1] failed: %0d", rdata);
        $display("PASS: tb_axi AW-first, W-first, RREADY=0 backpressure & full 2x2 matrix verified!");
        $finish;
    end
endmodule
