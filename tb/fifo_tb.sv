`timescale 1ns/1ps

module fifo_tb;

    ////////////////////////////////////////////////////////////
    // Parameters
    ////////////////////////////////////////////////////////////
    parameter DATA_WIDTH = 8;
    parameter DEPTH      = 16;

    ////////////////////////////////////////////////////////////
    // DUT Signals
    ////////////////////////////////////////////////////////////
    logic clk;
    logic rst;

    logic wr_en;
    logic rd_en;

    logic [DATA_WIDTH-1:0] data_in;
    logic [DATA_WIDTH-1:0] data_out;

    logic full;
    logic empty;

    logic overflow;
    logic underflow;

    logic [$clog2(DEPTH):0] count;

    ////////////////////////////////////////////////////////////
    // DUT Instance
    ////////////////////////////////////////////////////////////
    fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
    ) dut (
        .clk(clk), .rst(rst),
        .wr_en(wr_en), .rd_en(rd_en),
        .data_in(data_in), .data_out(data_out),
        .full(full), .empty(empty),
        .overflow(overflow), .underflow(underflow),
        .count(count)
    );

    ////////////////////////////////////////////////////////////
    // Clock Generator (100 MHz)
    ////////////////////////////////////////////////////////////
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    ////////////////////////////////////////////////////////////
    // Optimized Pipeline Tasks
    ////////////////////////////////////////////////////////////
    
    // Drives write enable for exactly ONE clock cycle
    task write_fifo(input [7:0] data);
    begin
        @(posedge clk);
        wr_en   <= 1'b1;
        data_in <= data;
        @(posedge clk);
        wr_en   <= 1'b0;
        data_in <= '0;
    end
    endtask

    // Drives read enable for exactly ONE clock cycle
    task read_fifo;
    begin
        @(posedge clk);
        rd_en <= 1'b1;
        @(posedge clk);
        rd_en <= 1'b0;
    end
    endtask

    ////////////////////////////////////////////////////////////
    // Stimulus Execution
    ////////////////////////////////////////////////////////////
    initial begin
        // Reset/Initialization
        rst     = 0;
        wr_en   = 0;
        rd_en   = 0;
        data_in = 0;

        #20;
        rst = 1;
        #10; // Align to clear of clock boundaries

        //////////////////////////////////////////////////////
        // Basic Write (Now back-to-back, no dead cycles)
        //////////////////////////////////////////////////////
        fork
            write_fifo(8'h11);
            repeat(1) @(posedge clk); // Offset the next call slightly to prevent overlapping tasks
        join
        fork write_fifo(8'h22); join
        fork write_fifo(8'h33); join
        fork write_fifo(8'h44); join

        #20; // Let waves settle

        //////////////////////////////////////////////////////
        // Basic Read
        //////////////////////////////////////////////////////
        repeat(4) begin
            fork read_fifo(); join
        end

        //////////////////////////////////////////////////////
        // Simultaneous Read & Write
        //////////////////////////////////////////////////////
        @(posedge clk);
        wr_en   <= 1'b1;
        rd_en   <= 1'b1;
        data_in <= 8'hAA;

        @(posedge clk);
        wr_en   <= 1'b0;
        rd_en   <= 1'b0;
        data_in <= '0;

        //////////////////////////////////////////////////////
        // FIFO Fill to Max Capacity
        //////////////////////////////////////////////////////
        repeat(DEPTH) begin
            fork write_fifo($urandom_range(8'h00, 8'hFF)); join
        end

        //////////////////////////////////////////////////////
        // Trigger Overflow Condition
        //////////////////////////////////////////////////////
        fork write_fifo(8'hFF); join

        //////////////////////////////////////////////////////
        // Drain FIFO Completely
        //////////////////////////////////////////////////////
        repeat(DEPTH) begin
            fork read_fifo(); join
        end

        //////////////////////////////////////////////////////
        // Trigger Underflow Condition
        //////////////////////////////////////////////////////
        fork read_fifo(); join

        #100;
        $finish;
    end

    ////////////////////////////////////////////////////////////
    // Simulation Waveform Dump & System Monitoring
    ////////////////////////////////////////////////////////////
    initial begin
        $dumpfile("fifo_tb.vcd");
        $dumpvars(0, fifo_tb);
    end

    initial begin
        $monitor(
            "TIME=%0t | WR=%b RD=%b | DIN=%h DOUT=%h | COUNT=%0d | FULL=%b EMPTY=%b | OVF=%b UDF=%b",
            $time, wr_en, rd_en, data_in, data_out, count, full, empty, overflow, underflow
        );
    end

endmodule