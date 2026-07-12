`timescale 1ns/1ps

module uart_top_tb;

    ////////////////////////////////////////////////////////////
    // Parameters
    ////////////////////////////////////////////////////////////
    parameter MAX_BAUD_DIV = 64; // Expanded to allow clean division
    parameter DATA_WIDTH   = 8;
    parameter FIFO_DEPTH   = 16;
    parameter PARITY_MODE  = 0;

    ////////////////////////////////////////////////////////////
    // DUT Signals
    ////////////////////////////////////////////////////////////
    logic clk;
    logic rst;

    logic tx_write;
    logic [DATA_WIDTH-1:0] tx_write_data;

    logic rx_read;
    logic [DATA_WIDTH-1:0] rx_read_data;

    logic rx;
    logic tx;

    logic [$clog2(MAX_BAUD_DIV)-1:0] baud_div;

    logic tx_busy;
    logic rx_busy;

    logic tx_fifo_full;
    logic tx_fifo_empty;

    logic rx_fifo_full;
    logic rx_fifo_empty;

    logic parity_error;
    logic framing_error;
    logic overrun_error;

    ////////////////////////////////////////////////////////////
    // DUT Instance
    ////////////////////////////////////////////////////////////
    uart_top #(
        .MAX_BAUD_DIV(MAX_BAUD_DIV),
        .DATA_WIDTH(DATA_WIDTH),
        .FIFO_DEPTH(FIFO_DEPTH),
        .PARITY_MODE(PARITY_MODE)
    ) dut (
        .clk(clk), .rst(rst),
        .tx_write(tx_write), .tx_write_data(tx_write_data),
        .rx_read(rx_read), .rx_read_data(rx_read_data),
        .rx(rx), .tx(tx),
        .baud_div(baud_div),
        .tx_busy(tx_busy), .rx_busy(rx_busy),
        .tx_fifo_full(tx_fifo_full), .tx_fifo_empty(tx_fifo_empty),
        .rx_fifo_full(rx_fifo_full), .rx_fifo_empty(rx_fifo_empty),
        .parity_error(parity_error), .framing_error(framing_error), .overrun_error(overrun_error)
    );

    ////////////////////////////////////////////////////////////
    // Clock Generator (100 MHz)
    ////////////////////////////////////////////////////////////
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    ////////////////////////////////////////////////////////////
    // Hardware Wire Loopback
    ////////////////////////////////////////////////////////////
    assign rx = tx;

    ////////////////////////////////////////////////////////////
    // Tasks (Fixed to handle back-to-back operations properly)
    ////////////////////////////////////////////////////////////
    task send_byte(input [7:0] data);
    begin
        @(posedge clk);
        while(tx_fifo_full)
            @(posedge clk);

        tx_write      <= 1'b1;
        tx_write_data <= data;
        @(posedge clk);
        tx_write      <= 1'b0;
        tx_write_data <= '0;
    end
    endtask

    task read_byte;
    begin
        @(posedge clk);
        while(rx_fifo_empty) // Safety check: wait until data is in the FIFO
            @(posedge clk);
            
        rx_read <= 1'b1;
        @(posedge clk);
        rx_read <= 1'b0;
    end
    endtask

    ////////////////////////////////////////////////////////////
    // Stimulus Execution
    ////////////////////////////////////////////////////////////
    initial begin
        rst           = 0;
        tx_write      = 0;
        tx_write_data = 0;
        rx_read       = 0;
        baud_div      = 8; // s_baud_tick every 8 clocks. One serial bit = 8 * 16 = 128 clocks.

        #50;
        rst = 1;
        #20;

        //------------------------------------------------------
        // Case 1: Single Byte Verification
        //------------------------------------------------------
        $display("[TB] --- Starting Single Byte Test ---");
        send_byte(8'h55);

        // Wait explicitly for the TX controller to begin transmission
        @(posedge clk);
        wait(tx_busy == 1'b1); 
        // Wait for it to clear completely out of the RX Engine
        wait(rx_fifo_empty == 1'b0);

        read_byte();
        $display("[TB] Captured Data: %h (Expected: 55)", rx_read_data);

        //------------------------------------------------------
        // Case 2: Multi-Byte Burst Verification
        //------------------------------------------------------
        $display("[TB] --- Starting Multi-Byte Burst Test ---");
        send_byte(8'h11);
        send_byte(8'h22);
        send_byte(8'h33);
        send_byte(8'h44);
        send_byte(8'h55);

        // Wait until all 5 expected bytes have successfully looped back and filled the RX FIFO
        wait(dut.u_rx_fifo.count == 5);

        repeat(5) begin
            read_byte();
            $display("[TB] Captured Burst Data: %h", rx_read_data);
        end

        //------------------------------------------------------
        // Case 3: FIFO Stress / Overrun Testing
        //------------------------------------------------------
        $display("[TB] --- Starting FIFO Overflow Test ---");
        repeat(20) begin
            send_byte($urandom_range(8'h00, 8'hFF));
        end

        // Wait for active transmission loops to settle out
        wait(tx_busy == 1'b0 && rx_busy == 1'b0);
        #500;

        $finish;
    end

    ////////////////////////////////////////////////////////////
    // Monitor
    ////////////////////////////////////////////////////////////
    initial begin
        $dumpfile("uart_top_tb.vcd");
        $dumpvars(0, uart_top_tb);
    end

    initial begin
        $monitor(
            "T=%0t | TX/RX=%b | TX_BUSY=%b RX_BUSY=%b | TX_CNT=%0d RX_CNT=%0d | RX_DATA=%h | ERRORS(P/F/O)=%b%b%b",
            $time, tx, tx_busy, rx_busy, dut.tx_fifo_count, dut.rx_fifo_count, rx_read_data, parity_error, framing_error, overrun_error
        );
    end

endmodule