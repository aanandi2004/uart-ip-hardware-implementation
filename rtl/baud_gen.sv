module baud_rate_generator
#(
    parameter MAX_BAUD_DIV = 1024
)
(
    input  logic clk,
    input  logic rst,

    input  logic [$clog2(MAX_BAUD_DIV)-1:0] baud_div,

    output logic baud_tick,
    output logic [$clog2(MAX_BAUD_DIV)-1:0] counter
);

always_ff @(posedge clk or negedge rst)
begin
    if(!rst)
    begin
        counter   <= '0; // this is self sizing it adds no of 0's automatically as per the counter needed - through max_bud_div
        baud_tick <= 1'b0;
    end
    else
    begin
        baud_tick <= 1'b0;

        if(counter == baud_div - 1'b1)
        begin
            counter   <= '0;
            baud_tick <= 1'b1;
        end
        else
        begin
            counter <= counter + 1'b1;
        end
    end
end

endmodule
