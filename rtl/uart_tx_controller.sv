module uart_tx_controller
(
    input  logic       clk,
    input  logic       rst,

    // TX FIFO Interface
    input  logic       tx_fifo_empty,
    output logic       tx_fifo_rd_en,
    input  logic [7:0] tx_fifo_data,

    // UART TX Interface
    input  logic       tx_busy,
    input  logic       tx_done,
    output logic       tx_start,
    output logic [7:0] tx_data
);

    typedef enum logic {
        IDLE,
        LAUNCH_TX
    } state_t;

    state_t current_state, next_state;

    // Pipe the FIFO output directly to the UART core to remove the register layer
    assign tx_data = tx_fifo_data;

    ////////////////////////////////////////////////////////////
    // State Register
    ////////////////////////////////////////////////////////////
    always_ff @(posedge clk or negedge rst) begin
        if(!rst) begin
            current_state <= IDLE;
        end else begin
            current_state <= next_state;
        end
    end

    ////////////////////////////////////////////////////////////
    // Next State & Output Combinational Logic
    ////////////////////////////////////////////////////////////
    always_comb begin
        next_state    = current_state;
        tx_fifo_rd_en = 1'b0;
        tx_start      = 1'b0;

        unique case(current_state)
            IDLE: begin
                // If there is data and the transmitter is free, grab it immediately
                if (!tx_fifo_empty && !tx_busy) begin
                    tx_fifo_rd_en = 1'b1;  // Pop the FIFO *now*
                    next_state    = LAUNCH_TX;
                end
            end

            LAUNCH_TX: begin
                // On this clock edge, tx_fifo_data is perfectly valid on the bus
                tx_start   = 1'b1;         // Kick off the UART transmission
                next_state = IDLE;
            end

            default: next_state = IDLE;
        endcase
    end

endmodule