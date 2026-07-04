`timescale 1ns/1ps

module uart_top_tb;

reg clk;
reg rst_n;
reg tx_start;
reg [7:0] tx_data;
reg [9:0] baud_div;

wire tx;
wire tx_busy;
wire tx_done;

wire [7:0] rx_data;
wire rx_done;
wire rx_busy;

uart_top dut
(
    .clk(clk),
    .rst_n(rst_n),
    .tx_start(tx_start),
    .tx_data(tx_data),
    .baud_div(baud_div),
    .tx(tx),
    .tx_busy(tx_busy),
    .tx_done(tx_done),
    .rx_data(rx_data),
    .rx_done(rx_done),
    .rx_busy(rx_busy)
);

always #5 clk = ~clk;

initial
begin

    $dumpfile("uart_top_tb.vcd");
    $dumpvars(0, uart_top_tb);

    clk = 0;
    rst_n = 0;

    tx_start = 0;
    tx_data = 8'h00;

    baud_div = 10;

    #20;

    rst_n = 1;

    #50;

    tx_data = 8'hA5;
    tx_start = 1;

    #10;

    tx_start = 0;

    wait(rx_done);

    if(rx_data == 8'hA5)
        $display("PASS : Received = %h", rx_data);
    else
        $display("FAIL : Received = %h", rx_data);

    #200;

    $finish;

end

endmodule