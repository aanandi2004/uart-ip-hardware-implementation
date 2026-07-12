module fifo
#(
    parameter DATA_WIDTH = 8,
    parameter DEPTH      = 16,
    parameter ADDR_WIDTH = $clog2(DEPTH)
)
(
    input  logic clk,
    input  logic rst,

    input  logic wr_en,
    input  logic rd_en,

    input  logic [DATA_WIDTH-1:0] data_in,
    output logic [DATA_WIDTH-1:0] data_out,

    output logic full,
    output logic empty,

    output logic overflow,
    output logic underflow,
    output logic [ADDR_WIDTH:0] count
);

    logic [DATA_WIDTH-1:0] mem [0:DEPTH-1];
    
    // Pointers are 1 bit wider to differentiate full vs empty
    logic [ADDR_WIDTH:0] wr_ptr;
    logic [ADDR_WIDTH:0] rd_ptr;

    // Status Flags based on pointers
    assign empty = (wr_ptr == rd_ptr);
    assign full  = (wr_ptr[ADDR_WIDTH-1:0] == rd_ptr[ADDR_WIDTH-1:0]) && (wr_ptr[ADDR_WIDTH] != rd_ptr[ADDR_WIDTH]);
    assign count = wr_ptr - rd_ptr;

    always_ff @(posedge clk or negedge rst) begin
        if(!rst) begin
            wr_ptr    <= '0;
            rd_ptr    <= '0;
            data_out  <= '0;
            overflow  <= 1'b0;
            underflow <= 1'b0;
        end else begin
            // Pulse flags; change to sticky if tracking via status registers
            overflow  <= 1'b0;
            underflow <= 1'b0;

            // Safe Write
            if (wr_en && !full) begin
                mem[wr_ptr[ADDR_WIDTH-1:0]] <= data_in;
                wr_ptr <= wr_ptr + 1'b1;
            end else if (wr_en && full && !rd_en) begin
                overflow <= 1'b1;
            end

            // Safe Read
            if (rd_en && !empty) begin
                data_out <= mem[rd_ptr[ADDR_WIDTH-1:0]];
                rd_ptr   <= rd_ptr + 1'b1;
            end else if (rd_en && empty) begin
                underflow <= 1'b1;
            end
        end
    end

endmodule