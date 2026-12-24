module uart_rx #(
    parameter DATA_BITS = 8,
    parameter SB_TICK   = 16
)(
    input  wire                 clk,
    input  wire                 rst_n,
    input  wire                 rx,
    input  wire                 s_tick,
    output wire [DATA_BITS-1:0] dout,
    output reg                  rx_done_tick,
    output reg                  frame_err
);
    localparam [1:0] IDLE  = 2'd0,
                     START = 2'd1,
                     DATA  = 2'd2,
                     STOP  = 2'd3;

    reg [1:0]           state;
    reg [3:0]           s_cnt;
    reg [2:0]           b_cnt;
    reg [DATA_BITS-1:0] shift_reg;

    assign dout = shift_reg;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state        <= IDLE;
            s_cnt        <= 0;
            b_cnt        <= 0;
            shift_reg    <= 0;
            rx_done_tick <= 1'b0;
            frame_err    <= 1'b0;
        end else begin
            rx_done_tick <= 1'b0;
            case (state)
                IDLE: begin
                    frame_err <= 1'b0;
                    if (!rx) begin
                        state <= START;
                        s_cnt <= 0;
                    end
                end
                START: begin
                    if (s_tick) begin
                        if (s_cnt == 4'd7) begin
                            if (!rx) begin
                                state <= DATA;
                                s_cnt <= 0;
                                b_cnt <= 0;
                            end else begin
                                state <= IDLE;
                            end
                        end else begin
                            s_cnt <= s_cnt + 1'b1;
                        end
                    end
                end
                DATA: begin
                    if (s_tick) begin
                        if (s_cnt == 4'd15) begin
                            s_cnt     <= 0;
                            shift_reg <= {rx, shift_reg[DATA_BITS-1:1]};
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
                    if (s_tick) begin
                        if (s_cnt == SB_TICK - 1) begin
                            state        <= IDLE;
                            rx_done_tick <= 1'b1;
                            frame_err    <= ~rx;
                        end else begin
                            s_cnt <= s_cnt + 1'b1;
                        end
                    end
                end
            endcase
        end
    end
endmodule