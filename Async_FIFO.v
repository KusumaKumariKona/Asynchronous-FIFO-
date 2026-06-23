module async_fifo #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 4)
    (wr_clk, rd_clk, rst_n, wr_en, rd_en, din, dout, full, empty);

input wr_clk;
input rd_clk;
  
input rst_n;

input wr_en;
input rd_en;

input [DATA_WIDTH-1:0] din;
  
output reg [DATA_WIDTH-1:0] dout;
  
output full;
output empty;
  
localparam DEPTH = 1 << ADDR_WIDTH;

reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

  
// Binary pointers
  
reg [ADDR_WIDTH:0] wr_ptr_bin;
reg [ADDR_WIDTH:0] rd_ptr_bin;

wire [ADDR_WIDTH:0] wr_ptr_bin_next;
wire [ADDR_WIDTH:0] rd_ptr_bin_next;

  
//Gray pointers
  
reg [ADDR_WIDTH:0] wr_ptr_gray;
reg [ADDR_WIDTH:0] rd_ptr_gray;
  
wire [ADDR_WIDTH:0] wr_ptr_gray_next;
wire [ADDR_WIDTH:0] rd_ptr_gray_next;

assign wr_ptr_bin_next  = wr_ptr_bin + (wr_en && !full);
assign rd_ptr_bin_next  = rd_ptr_bin + (rd_en && !empty);

assign wr_ptr_gray_next = (wr_ptr_bin_next >> 1) ^ wr_ptr_bin_next;
assign rd_ptr_gray_next = (rd_ptr_bin_next >> 1) ^ rd_ptr_bin_next;

  
//Writing into FIFO
  
always @(posedge wr_clk or negedge rst_n)
begin
    if(!rst_n)
    begin
        wr_ptr_bin  <= 0;
        wr_ptr_gray <= 0;
    end
    else
    begin
        if(wr_en && !full)
            mem[wr_ptr_bin[ADDR_WIDTH-1:0]] <= din;

        wr_ptr_bin  <= wr_ptr_bin_next;
        wr_ptr_gray <= wr_ptr_gray_next;
    end
end

  
//Reading from FIFO
  
always @(posedge rd_clk or negedge rst_n)
begin
    if(!rst_n)
    begin
        rd_ptr_bin  <= 0;
        rd_ptr_gray <= 0;
        dout        <= 0;
    end
    else
    begin
        if(rd_en && !empty)
            dout <= mem[rd_ptr_bin[ADDR_WIDTH-1:0]];

        rd_ptr_bin  <= rd_ptr_bin_next;
        rd_ptr_gray <= rd_ptr_gray_next;
    end
end

  
//Synchronizing pointers
  
reg [ADDR_WIDTH:0] rd_gray_sync1, rd_gray_sync2;
reg [ADDR_WIDTH:0] wr_gray_sync1, wr_gray_sync2;

  
// Synchronizing read pointer into write clock domain
  
always @(posedge wr_clk or negedge rst_n)
begin
    if(!rst_n)
    begin
        rd_gray_sync1 <= 0;
        rd_gray_sync2 <= 0;
    end
    else
    begin
        rd_gray_sync1 <= rd_ptr_gray;
        rd_gray_sync2 <= rd_gray_sync1;
    end
end

  
// Synchronizing  write pointer into read clock domain

always @(posedge rd_clk or negedge rst_n)
begin
    if(!rst_n)
    begin
        wr_gray_sync1 <= 0;
        wr_gray_sync2 <= 0;
    end
    else
    begin
        wr_gray_sync1 <= wr_ptr_gray;
        wr_gray_sync2 <= wr_gray_sync1;
    end
end

//--------------------------------------------------
// Empty detection
//--------------------------------------------------
assign empty = (rd_ptr_gray == wr_gray_sync2);

//--------------------------------------------------
// Full detection
//--------------------------------------------------
assign full =
    (wr_ptr_gray_next ==
    {~rd_gray_sync2[ADDR_WIDTH:ADDR_WIDTH-1],
      rd_gray_sync2[ADDR_WIDTH-2:0]});

endmodule
