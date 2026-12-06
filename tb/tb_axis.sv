`timescale 1ns / 1ps

module tb_axis;
    reg clk = 0;
    always #5 clk = ~clk;

    reg aresetn = 0;
    reg [31:0] s_tdata = 0;
    reg        s_tvalid = 0;
    wire       s_tready;
    reg        s_tlast = 0;

    wire [31:0] m_tdata;
    wire        m_tvalid;
    reg         m_tready = 1;
    wire        m_tlast;
    wire        err_tlast;

    axis_systolic_wrapper #(.N(2), .DATA_WIDTH(16), .ACC_WIDTH(32), .PIPE_STAGE(0)) dut (
        .aclk(clk), .aresetn(aresetn),
        .s_axis_tdata(s_tdata), .s_axis_tvalid(s_tvalid), .s_axis_tready(s_tready), .s_axis_tlast(s_tlast),
        .m_axis_tdata(m_tdata), .m_axis_tvalid(m_tvalid), .m_axis_tready(m_tready), .m_axis_tlast(m_tlast),
        .err_tlast(err_tlast)
    );

    integer i;
    reg [31:0] pkt1 [0:7];
    reg [31:0] exp1 [0:3];

    initial begin
        // A = [[1,2],[3,4]], B = [[5,6],[7,8]] -> C = [19, 22, 43, 50]
        pkt1[0]=1; pkt1[1]=2; pkt1[2]=3; pkt1[3]=4;
        pkt1[4]=5; pkt1[5]=6; pkt1[6]=7; pkt1[7]=8;
        exp1[0]=19; exp1[1]=22; exp1[2]=43; exp1[3]=50;

        #20; aresetn = 1;

        // 1) Premature TLAST on word 0 -> expect err_tlast == 1 and recovery
        @(posedge clk);
        s_tvalid <= 1; s_tdata <= 32'd99; s_tlast <= 1;
        @(posedge clk); #1;
        if (!err_tlast) $fatal(1, "Expected err_tlast on premature TLAST!");
        s_tvalid <= 0; s_tlast <= 0;

        // 2) Valid packet 1 with M_AXIS backpressure (m_tready = 0)
        for (i = 0; i < 8; i = i + 1) begin
            @(posedge clk);
            s_tvalid <= 1; s_tdata <= pkt1[i]; s_tlast <= (i == 7);
        end
        @(posedge clk);
        s_tvalid <= 0; s_tlast <= 0;

        m_tready <= 0;
        wait(m_tvalid);
        repeat(3) @(posedge clk);
        if (!m_tvalid || $signed(m_tdata) !== exp1[0])
            $fatal(1, "AXIS backpressure failed: got %0d", $signed(m_tdata));
        m_tready <= 1;

        for (i = 0; i < 4; i = i + 1) begin
            @(posedge clk);
            while (!m_tvalid) @(posedge clk);
            if ($signed(m_tdata) !== exp1[i])
                $fatal(1, "AXIS C[%0d] mismatch: got %0d, expected %0d", i, $signed(m_tdata), exp1[i]);
            if (i == 3 && !m_tlast) $fatal(1, "Missing m_tlast on final word!");
        end

        $display("PASS: tb_axis TLAST error/recovery, TREADY backpressure & full output verified!");
        $finish;
    end
endmodule
