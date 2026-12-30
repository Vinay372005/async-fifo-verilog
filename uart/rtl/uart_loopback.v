`timescale 1ns/1ps
// Top: TX output wire goes straight into RX input.
module uart_loopback #(
    parameter CLKS_PER_BIT = 16
)(
    input        clk,
    input        rst_n,
    input        start,
    input  [7:0] tx_data,
    output       busy,
    output [7:0] rx_data,
    output       rx_valid,
    output       frame_err,
    output       line
);
    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_tx (
        .clk(clk), .rst_n(rst_n), .start(start), .data(tx_data),
        .tx(line), .busy(busy)
    );

    uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_rx (
        .clk(clk), .rst_n(rst_n), .rx(line),
        .data(rx_data), .valid(rx_valid), .frame_err(frame_err)
    );
endmodule
