`timescale 1ns/1ps

module uart_tx_tb;

reg clk;
reg rst_n;
reg baud_tick;
reg tx_start;
reg [7:0] tx_data;

wire tx;
wire tx_busy;
wire tx_done;

uart_tx dut
(
    .clk(clk),
    .rst_n(rst_n),
    .baud_tick(baud_tick),
    .tx_start(tx_start),
    .tx_data(tx_data),
    .tx(tx),
    .tx_busy(tx_busy),
    .tx_done(tx_done)
);

always #5 clk = ~clk;

always
begin
    baud_tick = 0;
    #80;
    baud_tick = 1;
    #10;
    baud_tick = 0;
end

initial
begin
    $dumpfile("uart_tx_tb.vcd");
    $dumpvars(0, uart_tx_tb);

    clk = 0;
    rst_n = 0;
    tx_start = 0;
    tx_data = 8'hA5;

    #20 rst_n = 1;

    #30;

    tx_start = 1;

    #10;

    tx_start = 0;

    #1200;

    $finish;
end

endmodule