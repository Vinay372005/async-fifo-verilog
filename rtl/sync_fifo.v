// Synchronous (single-clock) FIFO, 16 entries x 8 bits
// Step 1 of the project: extra pointer bit distinguishes full from empty
module sync_fifo #(parameter DW = 8, AW = 4)
(
  input              clk, rst_n,
  input              wr_en, rd_en,
  input  [DW-1:0]    din,
  output reg [DW-1:0] dout,
  output             full, empty
);
  reg [DW-1:0] mem [0:(1<<AW)-1];
  reg [AW:0]   wptr, rptr;          // one extra bit

  assign empty = (wptr == rptr);
  assign full  = (wptr[AW] != rptr[AW]) &&
                 (wptr[AW-1:0] == rptr[AW-1:0]);

  // write
  always @(posedge clk or negedge rst_n)
    if (!rst_n) wptr <= 0;
    else if (wr_en && !full) wptr <= wptr + 1;

  always @(posedge clk)
    if (wr_en && !full) mem[wptr[AW-1:0]] <= din;

  // read
  always @(posedge clk or negedge rst_n)
    if (!rst_n) begin rptr <= 0; dout <= 0; end
    else if (rd_en && !empty) begin
      dout <= mem[rptr[AW-1:0]];
      rptr <= rptr + 1;
    end
endmodule
