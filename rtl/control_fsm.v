// =============================================================================
// Module: control_fsm
// Description:
//   Controls accelerator execution: IDLE -> COMPUTE -> DONE.
//   Total compute cycles = (3*N - 2) + PIPE_STAGE.
// =============================================================================
module control_fsm #(
    parameter N          = 3,
    parameter PIPE_STAGE = 0,
    parameter CNT_WIDTH  = 8
)(
    input  wire                 clk,
    input  wire                 rst_n,
    input  wire                 start,
    output reg                  load_en,
    output reg                  array_en,
    output reg                  clear_acc,
    output reg                  capture_en,
    output reg                  done,
    output reg  [CNT_WIDTH-1:0] cycle_cnt
);

    localparam [1:0] S_IDLE    = 2'd0,
                     S_COMPUTE = 2'd1,
                     S_DONE    = 2'd2;

    localparam TOTAL_CYCLES = (3 * N - 2) + PIPE_STAGE;

    reg [1:0] state, next_state;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= S_IDLE;
            cycle_cnt <= {CNT_WIDTH{1'b0}};
        end else begin
            state <= next_state;
            if (state == S_COMPUTE)
                cycle_cnt <= cycle_cnt + 1'b1;
            else
                cycle_cnt <= {CNT_WIDTH{1'b0}};
        end
    end

    always @(*) begin
        next_state = state;
        load_en    = 1'b0;
        array_en   = 1'b0;
        clear_acc  = 1'b0;
        capture_en = 1'b0;
        done       = 1'b0;

        case (state)
            S_IDLE: begin
                if (start) begin
                    load_en    = 1'b1;
                    next_state = S_COMPUTE;
                end
            end

            S_COMPUTE: begin
                array_en  = 1'b1;
                clear_acc = (cycle_cnt == {CNT_WIDTH{1'b0}});
                if (cycle_cnt == TOTAL_CYCLES - 1) begin
                    next_state = S_DONE;
                end
            end

            S_DONE: begin
                capture_en = 1'b1;
                done       = 1'b1;
                next_state = S_IDLE;
            end

            default: next_state = S_IDLE;
        endcase
    end

endmodule
