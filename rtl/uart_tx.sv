module uart_tx
#(
    parameter DATA_WIDTH  = 8,
    parameter PARITY_MODE = 0 
    // 0 : No Parity
    // 1 : Even Parity
    // 2 : Odd Parity
)
(
    input  logic clk,
    input  logic rst,

    input  logic baud_tick,

    input  logic tx_start,
    input  logic [DATA_WIDTH-1:0] tx_data,

    output logic tx,
    output logic tx_busy,
    output logic tx_done
);

    typedef enum logic [2:0]
    {
        IDLE,
        START,
        DATA,
        PARITY,
        STOP
    } state_t;

    state_t current_state, next_state;

    logic [DATA_WIDTH-1:0] shift_reg;
    logic [$clog2(DATA_WIDTH):0] bit_counter;
    logic parity_reg; 

    // Combinational parity calculation helper
    logic comb_parity;
    always_comb begin
        unique case(PARITY_MODE)
            1:       comb_parity = ^tx_data;
            2:       comb_parity = ~(^tx_data);
            default: comb_parity = 1'b0;
        endcase
    end

    // State Transitions & Registered Data Paths
    always_ff @(posedge clk or negedge rst) begin
        if(!rst) begin
            current_state <= IDLE;
            shift_reg     <= '0;
            bit_counter   <= '0;
            parity_reg    <= 1'b0;
            tx            <= 1'b1;
            tx_busy       <= 1'b0;
            tx_done       <= 1'b0;
        end else begin
            current_state <= next_state;
            tx_done       <= 1'b0; // Default pulse

            unique case(current_state)
                IDLE: begin
                    tx      <= 1'b1;
                    tx_busy <= 1'b0;
                    if(tx_start) begin
                        shift_reg   <= tx_data;
                        parity_reg  <= comb_parity; 
                        bit_counter <= '0;
                        tx_busy     <= 1'b1; 
                    end
                end

                START: begin
                    if(baud_tick) begin
                        tx <= shift_reg[0]; // Set up first data bit right on the boundary
                    end else begin
                        tx <= 1'b0; // Hold start bit
                    end
                    tx_busy <= 1'b1;
                end

                DATA: begin
                    tx_busy <= 1'b1;
                    if(baud_tick) begin
                        if(bit_counter == DATA_WIDTH-1) begin
                            if(PARITY_MODE != 0)
                                tx <= parity_reg;
                            else
                                tx <= 1'b1; // Drive stop bit high
                        end else begin
                            tx <= shift_reg[1]; // Lookahead to prevent 1-clock lag
                        end
                        shift_reg   <= {1'b0, shift_reg[DATA_WIDTH-1:1]};
                        bit_counter <= bit_counter + 1'b1;
                    end
                end

                PARITY: begin
                    tx_busy <= 1'b1;
                    if(baud_tick) begin
                        tx <= 1'b1; // Drive stop bit high
                    end else begin
                        tx <= parity_reg;
                    end
                end

                STOP: begin
                    tx      <= 1'b1;
                    tx_busy <= 1'b1;
                    if(baud_tick) begin
                        tx_done <= 1'b1; 
                    end
                end
            endcase
        end
    end

    // Next State Logic
    always_comb begin
        next_state = current_state;

        unique case(current_state)
            IDLE: begin
                if(tx_start) 
                    next_state = START;
            end

            START: begin
                if(baud_tick) 
                    next_state = DATA;
            end

            DATA: begin
                if(baud_tick && (bit_counter == DATA_WIDTH-1)) begin
                    if(PARITY_MODE == 0)
                        next_state = STOP;
                    else
                        next_state = PARITY;
                end
            end

            PARITY: begin
                if(baud_tick) 
                    next_state = STOP;
            end

            STOP: begin
                if(baud_tick) begin
                    if (tx_start)
                        next_state = START;
                    else
                        next_state = IDLE;
                end
            end

            default: next_state = IDLE;
        endcase
    end

endmodule