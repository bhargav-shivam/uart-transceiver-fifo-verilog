module uart_top #(
    parameter CLK_FREQ   = 50000000,
    parameter BAUD_RATE  = 115200,
    parameter DATA_BITS  = 8,
    parameter SB_TICK    = 16,
    parameter FIFO_ADDR  = 4
)(
    input  wire                 clk,
    input  wire                 rst_n,
    input  wire                 wr_uart,
    input  wire                 rd_uart,
    input  wire                 rx,
    input  wire [DATA_BITS-1:0] w_data,
    output wire                 tx,
    output wire [DATA_BITS-1:0] r_data,
    output wire                 tx_full,
    output wire                 rx_empty,
    output wire                 frame_err
);
    wire                 s_tick;
    wire                 tx_fifo_empty;
    wire                 tx_busy;
    wire                 tx_start;
    wire [DATA_BITS-1:0] tx_fifo_out;
    wire                 rx_done_tick;
    wire [DATA_BITS-1:0] rx_data_out;
    wire                 rx_fifo_full;

    assign tx_start = !tx_fifo_empty && !tx_busy;

    baud_gen #(
        .CLK_FREQ  (CLK_FREQ),
        .BAUD_RATE (BAUD_RATE)
    ) u_baud_gen (
        .clk   (clk),
        .rst_n (rst_n),
        .tick  (s_tick)
    );

    sync_fifo #(
        .DATA_WIDTH (DATA_BITS),
        .ADDR_WIDTH (FIFO_ADDR)
    ) u_tx_fifo (
        .clk   (clk),
        .rst_n (rst_n),
        .wr_en (wr_uart),
        .rd_en (tx_start),
        .din   (w_data),
        .dout  (tx_fifo_out),
        .full  (tx_full),
        .empty (tx_fifo_empty)
    );

    uart_tx #(
        .DATA_BITS (DATA_BITS),
        .SB_TICK   (SB_TICK)
    ) u_uart_tx (
        .clk          (clk),
        .rst_n        (rst_n),
        .tx_start     (tx_start),
        .s_tick       (s_tick),
        .din          (tx_fifo_out),
        .tx           (tx),
        .tx_done_tick (),
        .tx_busy      (tx_busy)
    );

    uart_rx #(
        .DATA_BITS (DATA_BITS),
        .SB_TICK   (SB_TICK)
    ) u_uart_rx (
        .clk          (clk),
        .rst_n        (rst_n),
        .rx           (rx),
        .s_tick       (s_tick),
        .dout         (rx_data_out),
        .rx_done_tick (rx_done_tick),
        .frame_err    (frame_err)
    );

    sync_fifo #(
        .DATA_WIDTH (DATA_BITS),
        .ADDR_WIDTH (FIFO_ADDR)
    ) u_rx_fifo (
        .clk   (clk),
        .rst_n (rst_n),
        .wr_en (rx_done_tick && !frame_err),
        .rd_en (rd_uart),
        .din   (rx_data_out),
        .dout  (r_data),
        .full  (rx_fifo_full),
        .empty (rx_empty)
    );
endmodule