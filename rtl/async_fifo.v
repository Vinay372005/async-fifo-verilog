// Asynchronous FIFO with Gray-code pointers and 2-flop synchronizers
// 16 entries x 8 bits (DW = data width, AW = address width)
module async_fifo #(parameter DW = 8, AW = 4)
(
  // write side
  input               wclk, wrst_n, wr_en,
  input      [DW-1:0] din,
  output reg          full,
  // read side
  input               rclk, rrst_n, rd_en,
  output reg [DW-1:0] dout,
  output reg          empty
);
  reg [DW-1:0] mem [0:(1<<AW)-1];

  reg [AW:0] wbin, wgray;           // write pointer: binary + Gray
  reg [AW:0] rbin, rgray;           // read pointer:  binary + Gray
  reg [AW:0] rgray_s1, rgray_s2;    // read pointer synced into write clock
  reg [AW:0] wgray_s1, wgray_s2;    // write pointer synced into read clock

  // next pointer values
  wire [AW:0] wbin_next  = wbin + (wr_en & ~full);
  wire [AW:0] wgray_next = (wbin_next >> 1) ^ wbin_next;
  wire [AW:0] rbin_next  = rbin + (rd_en & ~empty);
  wire [AW:0] rgray_next = (rbin_next >> 1) ^ rbin_next;

  // ---------------- WRITE CLOCK DOMAIN ----------------
  always @(posedge wclk)
    if (wr_en && !full) mem[wbin[AW-1:0]] <= din;

  always @(posedge wclk or negedge wrst_n)
    if (!wrst_n) begin wbin <= 0; wgray <= 0; full <= 0; end
    else begin
      wbin  <= wbin_next;
      wgray <= wgray_next;
      // full: top 2 bits inverted, rest equal
      full  <= (wgray_next == {~rgray_s2[AW:AW-1], rgray_s2[AW-2:0]});
    end

  // sync read pointer into write clock (2 flops)
  always @(posedge wclk or negedge wrst_n)
    if (!wrst_n) begin rgray_s1 <= 0; rgray_s2 <= 0; end
    else         begin rgray_s1 <= rgray; rgray_s2 <= rgray_s1; end

  // ---------------- READ CLOCK DOMAIN ----------------
  always @(posedge rclk or negedge rrst_n)
    if (!rrst_n) begin rbin <= 0; rgray <= 0; empty <= 1; dout <= 0; end
    else begin
      rbin  <= rbin_next;
      rgray <= rgray_next;
      empty <= (rgray_next == wgray_s2);
      if (rd_en && !empty) dout <= mem[rbin[AW-1:0]];
    end

  // sync write pointer into read clock (2 flops)
  always @(posedge rclk or negedge rrst_n)
    if (!rrst_n) begin wgray_s1 <= 0; wgray_s2 <= 0; end
    else         begin wgray_s1 <= wgray; wgray_s2 <= wgray_s1; end
endmodule
