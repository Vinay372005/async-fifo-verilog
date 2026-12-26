// Self-checking corner-case testbench for async_fifo
// Tests: read when empty, write when full, reader faster than writer,
//        reset in the middle of operation
`timescale 1ns/1ps
module tb;
  reg wclk = 0, rclk = 0, rst_n = 0, wr_en = 0, rd_en = 0;
  reg  [7:0] din = 0, v;
  wire [7:0] dout;
  wire full, empty;
  real wh = 5.0, rh = 13.5;              // half clock periods (ns)
  integer errors = 0, i, wi, ri, accepted;
  reg ok, ok_w, ok_r;

  async_fifo dut(.wclk(wclk), .wrst_n(rst_n), .wr_en(wr_en), .din(din), .full(full),
                 .rclk(rclk), .rrst_n(rst_n), .rd_en(rd_en), .dout(dout), .empty(empty));

  always #(wh) wclk = ~wclk;
  always #(rh) rclk = ~rclk;

  // ---------- helper tasks ----------
  task check(input cond, input [8*40:1] msg);
    if (!cond) begin $display("ERROR: %0s (time %0t)", msg, $time); errors = errors + 1; end
  endtask

  task do_reset;
    begin rst_n = 0; wr_en = 0; rd_en = 0; #60; rst_n = 1; #60; end
  endtask

  task write_one(input [7:0] val, output accepted_flag);
    begin
      @(negedge wclk); accepted_flag = !full; wr_en = 1; din = val;
      @(negedge wclk); wr_en = 0;
    end
  endtask

  task read_one(output [7:0] val, output valid_flag);
    begin
      @(negedge rclk); valid_flag = !empty; rd_en = 1;
      @(posedge rclk); #1; val = dout;
      @(negedge rclk); rd_en = 0;
    end
  endtask

  // ---------- tests ----------
  initial begin
    $dumpfile("dump.vcd"); $dumpvars(0, tb);
    do_reset;

    // TEST 1: read when empty
    for (i = 0; i < 3; i = i + 1) begin
      read_one(v, ok);
      check(ok == 0, "T1: read allowed while empty");
    end
    check(empty == 1, "T1: empty not 1");
    check(dout == 0,  "T1: dout changed while empty");
    $display("Test 1 done: read when empty");

    // TEST 2: write when full (20 writes into 16 boxes)
    accepted = 0;
    for (i = 0; i < 20; i = i + 1) begin
      write_one(i, ok);
      if (ok) accepted = accepted + 1;
    end
    check(full == 1,       "T2: full not 1");
    check(accepted == 16,  "T2: wrong number of writes accepted");
    #200;
    for (i = 0; i < 16; i = i + 1) begin
      read_one(v, ok);
      check(ok == 1 && v == i, "T2: wrong data after overflow");
    end
    #200;
    check(empty == 1, "T2: not empty after reading 16");
    check(full == 0,  "T2: full stuck at 1");
    $display("Test 2 done: write when full");

    // TEST 3: reader faster than writer
    wh = 20.0; rh = 4.0;
    fork
      begin
        for (wi = 0; wi < 30; wi = wi + 1) begin
          write_one(wi + 100, ok_w);
          if (!ok_w) wi = wi - 1;            // retry if it was full
        end
      end
      begin
        ri = 0;
        while (ri < 30) begin
          wait (!empty);
          read_one(v, ok_r);
          if (ok_r) begin
            check(v == ri + 100, "T3: wrong order");
            ri = ri + 1;
          end
        end
      end
    join
    $display("Test 3 done: reader faster than writer");

    // TEST 4: reset in the middle
    wh = 5.0; rh = 13.5;
    for (i = 0; i < 5; i = i + 1) write_one(i, ok);
    do_reset;
    check(empty == 1, "T4: not empty after reset");
    check(full == 0,  "T4: full after reset");
    $display("Test 4 done: reset in the middle");

    if (errors == 0) $display("ALL TESTS PASSED");
    else             $display("FAILED: %0d errors", errors);
    $finish;
  end

  initial begin #200000 $display("TIMEOUT"); $finish; end
endmodule
