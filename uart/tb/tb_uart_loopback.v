`timescale 1ns/1ps
// Sends 20 random bytes TX -> wire -> RX and checks every one.
module tb_uart_loopback;
    localparam CPB = 16;

    reg        clk = 0, rst_n = 0, start = 0;
    reg  [7:0] tx_data = 0;
    wire       busy, rx_valid, frame_err, line;
    wire [7:0] rx_data;

    uart_loopback #(.CLKS_PER_BIT(CPB)) dut (
        .clk(clk), .rst_n(rst_n), .start(start), .tx_data(tx_data),
        .busy(busy), .rx_data(rx_data), .rx_valid(rx_valid),
        .frame_err(frame_err), .line(line)
    );

    always #5 clk = ~clk;   // 100 MHz

    // catch RX results
    reg       got_flag = 0, ferr_flag = 0;
    reg [7:0] got_byte;
    always @(posedge clk) begin
        if (rx_valid)  begin got_flag  <= 1; got_byte <= rx_data; end
        if (frame_err)       ferr_flag <= 1;
    end

    integer i, pass = 0, fail = 0;
    reg [7:0] b;

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_uart_loopback);

        repeat (5) @(posedge clk);
        rst_n = 1;
        repeat (5) @(posedge clk);

        for (i = 0; i < 20; i = i + 1) begin
            b = $random;
            wait (!busy);
            @(negedge clk);
            got_flag = 0; ferr_flag = 0;
            tx_data = b; start = 1;
            @(negedge clk);
            start = 0;
            wait (got_flag || ferr_flag);
            @(negedge clk);
            if (got_flag && got_byte == b) begin
                $display("Byte %0d: sent %h -> got %h  OK", i, b, got_byte);
                pass = pass + 1;
            end else begin
                $display("Byte %0d: sent %h -> got %h  FAIL (frame_err=%0d)", i, b, got_byte, ferr_flag);
                fail = fail + 1;
            end
        end

        if (fail == 0) $display("PASS: all %0d bytes received correctly", pass);
        else           $display("FAIL: %0d bytes wrong", fail);
        $finish;
    end

    initial begin
        #2_000_000;
        $display("FAIL: timeout");
        $finish;
    end
endmodule
