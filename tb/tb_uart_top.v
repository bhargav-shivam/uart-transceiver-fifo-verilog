`timescale 1ns/1ps

module tb_uart_top;
    localparam CLK_PERIOD = 20;
    localparam CLK_FREQ   = 50000000;
    localparam BAUD_RATE  = 115200;

    reg        clk;
    reg        rst_n;
    reg        wr_uart;
    reg        rd_uart;
    reg  [7:0] w_data;
    reg        inject_err;
    wire       tx;
    wire       rx;
    wire [7:0] r_data;
    wire       tx_full;
    wire       rx_empty;
    wire       frame_err;

    reg [7:0] test_vec [0:3];
    integer i;
    integer errors;

    assign rx = inject_err ? 1'b0 : tx;

    uart_top #(
        .CLK_FREQ  (CLK_FREQ),
        .BAUD_RATE (BAUD_RATE),
        .DATA_BITS (8),
        .SB_TICK   (16),
        .FIFO_ADDR (4)
    ) dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .wr_uart   (wr_uart),
        .rd_uart   (rd_uart),
        .rx        (rx),
        .w_data    (w_data),
        .tx        (tx),
        .r_data    (r_data),
        .tx_full   (tx_full),
        .rx_empty  (rx_empty),
        .frame_err (frame_err)
    );

    initial clk = 1'b0;
    always #(CLK_PERIOD/2) clk = ~clk;

    task push_tx(input [7:0] data);
        begin
            @(posedge clk);
            w_data  <= data;
            wr_uart <= 1'b1;
            @(posedge clk);
            wr_uart <= 1'b0;
        end
    endtask

    initial begin
        $dumpfile("uart_tb.vcd");
        $dumpvars(0, tb_uart_top);

        test_vec[0] = 8'hA5;
        test_vec[1] = 8'h3C;
        test_vec[2] = 8'h7E;
        test_vec[3] = 8'hF1;

        rst_n      = 1'b0;
        wr_uart    = 1'b0;
        rd_uart    = 1'b0;
        w_data     = 8'h00;
        inject_err = 1'b0;
        errors     = 0;

        repeat (5) @(posedge clk);
        rst_n = 1'b1;

        for (i = 0; i < 4; i = i + 1)
            push_tx(test_vec[i]);

        for (i = 0; i < 4; i = i + 1) begin
            wait (!rx_empty);
            @(posedge clk);
            if (r_data !== test_vec[i]) begin
                $display("FAIL [%0d]: Expected 0x%02h, Got 0x%02h", i, test_vec[i], r_data);
                errors = errors + 1;
            end else begin
                $display("PASS [%0d]: Received 0x%02h", i, r_data);
            end
            rd_uart <= 1'b1;
            @(posedge clk);
            rd_uart <= 1'b0;
            @(posedge clk);
        end

        inject_err = 1'b1;
        #100000;
        inject_err = 1'b0;
        #20000;

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("TESTS FAILED WITH %0d ERRORS", errors);

        $finish;
    end
endmodule
