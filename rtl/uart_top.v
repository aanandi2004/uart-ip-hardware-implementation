module uart_top
(
    input wire clk,
    input wire rst_n,

    input wire tx_start,
    input wire [7:0] tx_data,

    input wire [$clog2(1024)-1:0] baud_div,

    output wire tx,
    output wire tx_busy,
    output wire tx_done,

    output wire [7:0] rx_data,
    output wire rx_done,
    output wire rx_busy
);

wire baud_tick;

baud_rate_generator brg
(
    .clk(clk),
    .rst_n(rst_n),
    .baud_div(baud_div),
    .baud_tick(baud_tick),
    .counter()
);

uart_tx tx_inst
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

uart_rx rx_inst
(
    .clk(clk),
    .rst_n(rst_n),
    .baud_tick(baud_tick),
    .rx(tx),
    .rx_data(rx_data),
    .rx_done(rx_done),
    .rx_busy(rx_busy)
);

endmodule