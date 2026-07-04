module uart_rx
(
    input  wire      clk,
    input  wire      rst_n,

    input  wire      baud_tick,
    input  wire      rx,

    output reg [7:0] rx_data,
    output reg       rx_done,
    output reg       rx_busy
);

localparam IDLE  = 2'd0;
localparam START = 2'd1;
localparam DATA  = 2'd2;
localparam STOP  = 2'd3;

reg [1:0] state;
reg [2:0] bit_count;
reg [7:0] shift_reg;

always @(posedge clk or negedge rst_n)
begin
    if(!rst_n)
    begin
        state     <= IDLE;
        bit_count <= 3'd0;
        shift_reg <= 8'd0;
        rx_data   <= 8'd0;
        rx_done   <= 1'b0;
        rx_busy   <= 1'b0;
    end
    else
    begin
        rx_done <= 1'b0;

        case(state)

        //-----------------------------------------------------
        // IDLE
        //-----------------------------------------------------
        IDLE:
        begin
            rx_busy <= 1'b0;

            if(rx == 1'b0)
            begin
                bit_count <= 3'd0;
                rx_busy   <= 1'b1;
                state     <= START;
            end
        end

        //-----------------------------------------------------
        // START BIT
        //-----------------------------------------------------
        START:
        begin
            if(baud_tick)
            begin
                if(rx == 1'b0)
                    state <= DATA;
                else
                    state <= IDLE;
            end
        end

        //-----------------------------------------------------
        // RECEIVE DATA
        //-----------------------------------------------------
        DATA:
        begin
            if(baud_tick)
            begin
                shift_reg[bit_count] <= rx;

                if(bit_count == 3'd7)
                    state <= STOP;
                else
                    bit_count <= bit_count + 1'b1;
            end
        end

        //-----------------------------------------------------
        // STOP BIT
        //-----------------------------------------------------
        STOP:
        begin
            if(baud_tick)
            begin
                if(rx == 1'b1)
                begin
                    rx_data <= shift_reg;
                    rx_done <= 1'b1;
                end

                rx_busy <= 1'b0;
                state   <= IDLE;
            end
        end

        default:
        begin
            state <= IDLE;
        end

        endcase
    end
end

endmodule