`timescale 1ns/1ps

module uart_rx_tb;

reg clk;
reg rst_n;
reg baud_tick;
reg rx;

wire [7:0] rx_data;
wire rx_done;
wire rx_busy;

uart_rx dut
(
    .clk(clk),
    .rst_n(rst_n),
    .baud_tick(baud_tick),
    .rx(rx),
    .rx_data(rx_data),
    .rx_done(rx_done),
    .rx_busy(rx_busy)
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

task send_byte;

input [7:0] data;

integer i;

begin

    rx = 0;

    #90;

    for(i=0;i<8;i=i+1)
    begin
        rx = data[i];
        #90;
    end

    rx = 1;

    #90;

end

endtask

initial
begin
    $dumpfile("uart_rx_tb.vcd");
    $dumpvars(0, uart_rx_tb);

    clk = 0;
    rst_n = 0;
    rx = 1;

    #20;

    rst_n = 1;

    #50;

    send_byte(8'h3C);

    #500;

    $finish;

end

endmodule