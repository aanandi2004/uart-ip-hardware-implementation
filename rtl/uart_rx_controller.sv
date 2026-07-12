module uart_rx_controller
(
    input  logic       clk,
    input  logic       rst,
    input  logic       clear_errors,    // Added to clear sticky hardware flags

    // UART RX Interface
    input  logic [7:0] rx_data,
    input  logic       rx_done,

    input  logic       parity_error,   // Single-cycle error pulse from core
    input  logic       framing_error,  // Single-cycle error pulse from core

    // RX FIFO Interface
    input  logic       rx_fifo_full,
    output logic       rx_fifo_wr_en,
    output logic [7:0] rx_fifo_data,

    // Sticky System Status Outputs
    output logic       sticky_overrun_error,
    output logic       sticky_parity_error,
    output logic       sticky_framing_error
);

    ////////////////////////////////////////////////////////////
    // Data Path
    ////////////////////////////////////////////////////////////
    assign rx_fifo_data = rx_data;

    ////////////////////////////////////////////////////////////
    // Sticky Error Tracking (Sequential)
    ////////////////////////////////////////////////////////////
    always_ff @(posedge clk or negedge rst) begin
        if(!rst) begin
            sticky_overrun_error <= 1'b0;
            sticky_parity_error  <= 1'b0;
            sticky_framing_error <= 1'b0;
        end else begin
            // Clear flags if requested by system register write
            if (clear_errors) begin
                sticky_overrun_error <= 1'b0;
                sticky_parity_error  <= 1'b0;
                sticky_framing_error <= 1'b0;
            end else begin
                // Overrun: Data arrived but FIFO could not swallow it
                if (rx_done && rx_fifo_full) begin
                    sticky_overrun_error <= 1'b1;
                end
                
                // Parity: Latch if core flagged bad parity on active packet complete
                if (rx_done && parity_error) begin
                    sticky_parity_error  <= 1'b1;
                end
                
                // Framing: Latch if core missed the STOP bit high-level condition
                if (rx_done && framing_error) begin
                    sticky_framing_error <= 1'b1;
                end
            end
        end
    end

    ////////////////////////////////////////////////////////////
    // FIFO Write Logic (Combinatorial)
    ////////////////////////////////////////////////////////////
    always_comb begin
        // Only write to FIFO if the data packet is completely healthy
        if (rx_done && !rx_fifo_full && !parity_error && !framing_error) begin
            rx_fifo_wr_en = 1'b1;
        end else begin
            rx_fifo_wr_en = 1'b0;
        end
    end

endmodule