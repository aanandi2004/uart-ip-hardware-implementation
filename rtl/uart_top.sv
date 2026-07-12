module uart_top
#(
    parameter MAX_BAUD_DIV = 1024,
    parameter DATA_WIDTH   = 8,
    parameter FIFO_DEPTH   = 16,
    parameter PARITY_MODE  = 0
)
(
    input  logic clk,
    input  logic rst,

    //------------------------------------------------------
    // CPU Interface
    //------------------------------------------------------
    input  logic                    tx_write,
    input  logic [DATA_WIDTH-1:0]   tx_write_data,

    input  logic                    rx_read,
    output logic [DATA_WIDTH-1:0]   rx_read_data,

    //------------------------------------------------------
    // UART Pins
    //------------------------------------------------------
    input  logic rx,
    output logic tx,

    //------------------------------------------------------
    // Configuration
    //------------------------------------------------------
    input  logic [$clog2(MAX_BAUD_DIV)-1:0] baud_div,

    //------------------------------------------------------
    // Status
    //------------------------------------------------------
    output logic tx_busy,
    output logic rx_busy,

    output logic tx_fifo_full,
    output logic tx_fifo_empty,

    output logic rx_fifo_full,
    output logic rx_fifo_empty,

    output logic parity_error,
    output logic framing_error,
    output logic overrun_error
);

    ////////////////////////////////////////////////////////////
    // Internal Signals
    ////////////////////////////////////////////////////////////
    logic s_baud_tick; // 16x oversampling clock tick
    logic tx_baud_tick; // 1x divided baud tick for transmitter

    logic tx_start;
    logic tx_done;
    logic [DATA_WIDTH-1:0] tx_data;

    logic [DATA_WIDTH-1:0] rx_data;
    logic rx_done;

    // Internal error pulses from receiver core
    logic rx_parity_err_pulse;
    logic rx_framing_err_pulse;

    ////////////////////////////////////////////////////////////
    // TX / RX FIFO Interconnect Wires
    ////////////////////////////////////////////////////////////
    logic tx_fifo_rd_en;
    logic [DATA_WIDTH-1:0] tx_fifo_data;
    logic tx_fifo_overflow;
    logic tx_fifo_underflow;
    logic [$clog2(FIFO_DEPTH):0] tx_fifo_count;

    logic rx_fifo_wr_en;
    logic [DATA_WIDTH-1:0] rx_fifo_data;
    logic rx_fifo_overflow;
    logic rx_fifo_underflow;
    logic [$clog2(FIFO_DEPTH):0] rx_fifo_count;

    ////////////////////////////////////////////////////////////
    // 16x Baud Rate Generator Instance
    ////////////////////////////////////////////////////////////
    baud_rate_generator
    #(
        .MAX_BAUD_DIV(MAX_BAUD_DIV)
    )
    u_brg
    (
        .clk(clk),
        .rst(rst),
        .baud_div(baud_div),
        .baud_tick(s_baud_tick), 
        .counter()
    );

    ////////////////////////////////////////////////////////////
    // TX Baud Tick Divider (Generates 1x tick for Transmitter)
    ////////////////////////////////////////////////////////////
    logic [3:0] tx_tick_div_count;
    always_ff @(posedge clk or negedge rst) begin
        if(!rst) begin
            tx_tick_div_count <= '0;
            tx_baud_tick      <= 1'b0;
        end else begin
            tx_baud_tick <= 1'b0;
            if(s_baud_tick) begin
                if(tx_tick_div_count == 4'd15) begin
                    tx_tick_div_count <= '0;
                    tx_baud_tick      <= 1'b1;
                end else begin
                    tx_tick_div_count <= tx_tick_div_count + 1'b1;
                end
            end
        end
    end

    ////////////////////////////////////////////////////////////
    // FIFOs
    ////////////////////////////////////////////////////////////
    fifo #(.DATA_WIDTH(DATA_WIDTH), .DEPTH(FIFO_DEPTH)) u_tx_fifo (
        .clk(clk), .rst(rst),
        .wr_en(tx_write), .rd_en(tx_fifo_rd_en),
        .data_in(tx_write_data), .data_out(tx_fifo_data),
        .full(tx_fifo_full), .empty(tx_fifo_empty),
        .overflow(tx_fifo_overflow), .underflow(tx_fifo_underflow),
        .count(tx_fifo_count)
    );

    fifo #(.DATA_WIDTH(DATA_WIDTH), .DEPTH(FIFO_DEPTH)) u_rx_fifo (
        .clk(clk), .rst(rst),
        .wr_en(rx_fifo_wr_en), .rd_en(rx_read),
        .data_in(rx_fifo_data), .data_out(rx_read_data),
        .full(rx_fifo_full), .empty(rx_fifo_empty),
        .overflow(rx_fifo_overflow), .underflow(rx_fifo_underflow),
        .count(rx_fifo_count)
    );

    ////////////////////////////////////////////////////////////
    // UART Core Engines
    ////////////////////////////////////////////////////////////
    uart_tx #(.DATA_WIDTH(DATA_WIDTH), .PARITY_MODE(PARITY_MODE)) u_uart_tx (
        .clk(clk), .rst(rst),
        .baud_tick(tx_baud_tick), 
        .tx_start(tx_start), .tx_data(tx_data),
        .tx(tx), .tx_busy(tx_busy), .tx_done(tx_done)
    );

    uart_rx #(.DATA_WIDTH(DATA_WIDTH), .PARITY_MODE(PARITY_MODE)) u_uart_rx (
        .clk(clk), .rst(rst),
        .s_baud_tick(s_baud_tick), 
        .rx(rx), .rx_data(rx_data),
        .rx_done(rx_done), .rx_busy(rx_busy),
        .parity_error(rx_parity_err_pulse),
        .framing_error(rx_framing_err_pulse)
    );

    ////////////////////////////////////////////////////////////
    // Peripheral Controller Implementations
    ////////////////////////////////////////////////////////////
    uart_tx_controller u_tx_controller (
        .clk(clk), .rst(rst),
        .tx_fifo_empty(tx_fifo_empty), .tx_fifo_rd_en(tx_fifo_rd_en), .tx_fifo_data(tx_fifo_data),
        .tx_busy(tx_busy), .tx_done(tx_done),
        .tx_start(tx_start), .tx_data(tx_data)
    );

    uart_rx_controller u_rx_controller (
        .clk(clk), .rst(rst),
        .rx_data(rx_data), .rx_done(rx_done),
        .parity_error(rx_parity_err_pulse),
        .framing_error(rx_framing_err_pulse),
        .rx_fifo_full(rx_fifo_full), .rx_fifo_wr_en(rx_fifo_wr_en), .rx_fifo_data(rx_fifo_data)
        // overrun_error port removed to match definition block
    );

    ////////////////////////////////////////////////////////////
    // Status Logic & Error Tracking
    ////////////////////////////////////////////////////////////
    always_ff @(posedge clk or negedge rst) begin
        if(!rst) begin
            parity_error  <= 1'b0;
            framing_error <= 1'b0;
            overrun_error <= 1'b0;
        end else begin
            if (rx_parity_err_pulse)  parity_error  <= 1'b1;
            if (rx_framing_err_pulse) framing_error <= 1'b1;
            
            // Top-Level hardware definition of an overrun condition
            if (rx_done && rx_fifo_full) begin
                overrun_error <= 1'b1;
            end
        end
    end

    ////////////////////////////////////////////////////////////
    // Simulation Assertions (Fixed warning compilation flags)
    ////////////////////////////////////////////////////////////
    `ifndef SYNTHESIS
    always @(posedge clk) begin
        if(tx_fifo_overflow)   $display("WARNING: UART TX FIFO Overflow");
        if(tx_fifo_underflow)  $display("WARNING: UART TX FIFO Underflow");
        if(rx_fifo_overflow)   $display("WARNING: UART RX FIFO Overflow");
        if(rx_fifo_underflow)  $display("WARNING: UART RX FIFO Underflow");
        if(rx_parity_err_pulse)  $display("WARNING: UART Parity Error Detected");
        if(rx_framing_err_pulse) $display("WARNING: UART Framing Error Detected");
        if(rx_done && rx_fifo_full) $display("WARNING: UART RX Overrun Error");
    end
    `endif

endmodule