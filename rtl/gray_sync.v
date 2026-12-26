// Step 2 of the project: Gray-code counter and 2-flop synchronizer

// Counter that outputs both binary and Gray code
module gray_counter #(parameter N = 5)
(
  input              clk, rst_n, en,
  output reg [N-1:0] bin,
  output     [N-1:0] gray
);
  always @(posedge clk or negedge rst_n)
    if (!rst_n)  bin <= 0;
    else if (en) bin <= bin + 1;

  assign gray = bin ^ (bin >> 1);      // binary -> Gray
endmodule

// 2-flop synchronizer: safely moves a signal into another clock domain
module sync_2ff #(parameter N = 5)
(
  input              clk, rst_n,
  input      [N-1:0] d,
  output reg [N-1:0] q
);
  reg [N-1:0] q1;
  always @(posedge clk or negedge rst_n)
    if (!rst_n) begin q1 <= 0; q <= 0; end
    else        begin q1 <= d; q <= q1; end
endmodule
