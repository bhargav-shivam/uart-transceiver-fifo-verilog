module uart_tx #(
    parameter DATA_BITS = 8,
    parameter SB_TICK   = 16
)(
    input  wire                 clk,
    input  wire                 rst_n,
    input  wire                 tx_start,
    input  wire                 s_tick,
    input  wire [DATA_BITS-1:0] din,
    output reg                  tx,
    output reg                  tx_done_tick,
    output wire                 tx_busy
);
    localparam [1:0] IDLE  = 2'd0,
                     START = 2'd1,
                     DATA  = 2'd2,
                     STOP  = 2'd3;

    reg [1:0]           state;
    reg [3:0]           s_cnt;
    reg [2:0]           b_cnt;
    reg [DATA_BITS-1:0] shift_reg;

    assign tx_busy = (state != IDLE);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state        <= IDLE;
            s_cnt        <= 0;
            b_cnt        <= 0;
            shift_reg    <= 0;
            tx           <= 1'b1;
            tx_done_tick <= 1'b0;
        end else begin
            tx_done_tick <= 1'b0;
            case (state)
                IDLE: begin
                    tx <= 1'b1;
                    if (tx_start) begin
                        state     <= START;
                        s_cnt     <= 0;
                        shift_reg <= din;
                    end
                end
                START: begin
                    tx <= 1'b0;
                    if (s_tick) begin
                        if (s_cnt == 4'd15) begin
                            state <= DATA;
                            s_cnt <= 0;
                            b_cnt <= 0;
                        end else begin
                            s_cnt <= s_cnt + 1'b1;
                        end
                    end
                end
                DATA: begin
                    tx <= shift_reg[0];
                    if (s_tick) begin
                        if (s_cnt == 4'd15) begin
                            s_cnt     <= 0;
                            shift_reg <= {1'b0, shift_reg[DATA_BITS-1:1]};
                            if (b_cnt == DATA_BITS - 1)
                                state <= STOP;
                            else
                                b_cnt <= b_cnt + 1'b1;
                        end else begin
                            s_cnt <= s_cnt + 1'b1;
                        end
                    end
                end
                STOP: begin
                    tx <= 1'b1;
                    if (s_tick) begin
                        if (s_cnt == SB_TICK - 1) begin
                            state        <= IDLE;
                            tx_done_tick <= 1'b1;
                        end else begin
                            s_cnt <= s_cnt + 1'b1;
                        end
                    end
                end
            endcase
        end
    end
endmodule