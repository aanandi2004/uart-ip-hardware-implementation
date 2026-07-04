`timescale 1ns/1ps

module baud_rate_generator_tb;

parameter MAX_BAUD_DIV = 1024;

reg clk;
reg rst_n;
reg [$clog2(MAX_BAUD_DIV)-1:0] baud_div;

wire baud_tick;
wire [$clog2(MAX_BAUD_DIV)-1:0] counter;

baud_rate_generator
#(
    .MAX_BAUD_DIV(MAX_BAUD_DIV)
)
dut
(
    .clk(clk),
    .rst_n(rst_n),
    .baud_div(baud_div),
    .baud_tick(baud_tick),
    .counter(counter)
);

always #5 clk = ~clk;

initial
begin
    $dumpfile("baud_rate_generator_tb.vcd");
    $dumpvars(0, baud_rate_generator_tb);

    clk = 0;
    rst_n = 0;
    baud_div = 10;

    #20;
    rst_n = 1;

    #300;

    $finish;
end

endmodule