module baud_rate_generator
#(
    parameter MAX_BAUD_DIV = 1024
)
(
    input  wire clk,
    input  wire rst_n,

    input  wire [$clog2(MAX_BAUD_DIV)-1:0] baud_div,

    output reg baud_tick,
    output reg [$clog2(MAX_BAUD_DIV)-1:0] counter
);

always @(posedge clk or negedge rst_n)
begin
    if(!rst_n)
    begin
        counter   <= 0;
        baud_tick <= 1'b0;
    end
    else
    begin
        if(counter == baud_div - 1)
        begin
            counter   <= 0;
            baud_tick <= 1'b1;
        end
        else
        begin
            counter   <= counter + 1'b1;
            baud_tick <= 1'b0;
        end
    end
end

endmodule