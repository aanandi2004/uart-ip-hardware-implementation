module uart_rx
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

    input  logic s_baud_tick, // 16x oversampling clock tick from generator
    input  logic rx,

    output logic [DATA_WIDTH-1:0] rx_data,
    output logic rx_done,
    output logic rx_busy,

    output logic parity_error,
    output logic framing_error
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

    // Internal Registers
    logic [DATA_WIDTH-1:0] shift_reg;
    logic [$clog2(DATA_WIDTH):0] bit_counter;
    logic [3:0] sample_counter; // Tracks 16 oversample ticks per bit

    // 2-Stage Metastability Synchronizer
    logic rx_sync_m, rx_sync;
    always_ff @(posedge clk or negedge rst) begin
        if(!rst) begin
            rx_sync_m <= 1'b1;
            rx_sync   <= 1'b1;
        end else begin
            rx_sync_m <= rx;
            rx_sync   <= rx_sync_m;
        end
    end

    // Combinational Expected Parity Calculation
    logic expected_parity;
    always_comb begin
        unique case(PARITY_MODE)
            1:       expected_parity = ^shift_reg;
            2:       expected_parity = ~(^shift_reg);
            default: expected_parity = 1'b0;
        endcase
    end

    // FSM and Data Path Sequential Logic
    always_ff @(posedge clk or negedge rst) begin
        if(!rst) begin
            current_state  <= IDLE;
            shift_reg      <= '0;
            bit_counter    <= '0;
            sample_counter <= '0;
            rx_data        <= '0;
            rx_done        <= 1'b0;
            rx_busy        <= 1'b0;
            parity_error   <= 1'b0;
            framing_error  <= 1'b0;
        end else begin
            current_state <= next_state;
            rx_done       <= 1'b0; // Default pulse

            unique case(current_state)
                IDLE: begin
                    rx_busy        <= 1'b0;
                    sample_counter <= '0;
                    bit_counter    <= '0;
                end

                START: begin
                    rx_busy <= 1'b1;
                    if(s_baud_tick) begin
                        if(sample_counter == 4'd7) begin
                            // Mid-bit reached! Re-verify start bit is actually low
                            if(rx_sync == 1'b0) begin
                                sample_counter <= '0; // reset for next bit
                            end else begin
                                current_state  <= IDLE; // Glitch detected, reject
                            end
                        end else begin
                            sample_counter <= sample_counter + 1'b1;
                        end
                    end
                end

                DATA: begin
                    rx_busy <= 1'b1;
                    if(s_baud_tick) begin
                        if(sample_counter == 4'd15) begin
                            sample_counter <= '0;
                            shift_reg      <= {rx_sync, shift_reg[DATA_WIDTH-1:1]};
                            bit_counter    <= bit_counter + 1'b1;
                        end else begin
                            sample_counter <= sample_counter + 1'b1;
                        end
                    end
                end

                PARITY: begin
                    rx_busy <= 1'b1;
                    if(s_baud_tick) begin
                        if(sample_counter == 4'd15) begin
                            sample_counter <= '0;
                            if(rx_sync != expected_parity)
                                parity_error <= 1'b1;
                            else
                                parity_error <= 1'b0;
                        end else begin
                            sample_counter <= sample_counter + 1'b1;
                        end
                    end
                end

                STOP: begin
                    rx_busy <= 1'b1;
                    if(s_baud_tick) begin
                        if(sample_counter == 4'd15) begin
                            sample_counter <= '0;
                            rx_done        <= 1'b1;
                            rx_data        <= shift_reg;
                            
                            if(rx_sync != 1'b1)
                                framing_error <= 1'b1;
                            else
                                framing_error <= 1'b0;
                        end else begin
                            sample_counter <= sample_counter + 1'b1;
                        end
                    end
                end
            endcase
        end
    end

    // Next State Combinational Logic
    always_comb begin
        next_state = current_state;

        unique case(current_state)
            IDLE: begin
                if(!rx_sync) // Start bit edge detection
                    next_state = START;
            end

            START: begin
                if(s_baud_tick && (sample_counter == 4'd7) && (rx_sync == 1'b0))
                    next_state = DATA;
            end

            DATA: begin
                if(s_baud_tick && (sample_counter == 4'd15) && (bit_counter == DATA_WIDTH-1)) begin
                    if(PARITY_MODE == 0)
                        next_state = STOP;
                    else
                        next_state = PARITY;
                end
            end

            PARITY: begin
                if(s_baud_tick && (sample_counter == 4'd15))
                    next_state = STOP;
            end

            STOP: begin
                if(s_baud_tick && (sample_counter == 4'd15)) begin
                    next_state = IDLE;
                end
            end

            default: next_state = IDLE;
        endcase
    end

endmodule