`timescale 1ns/1ps
// Baud rate generator: gives a 1-clock "tick" every CLKS_PER_BIT clocks.
// Real use: 100 MHz / 115200 baud = 868. Simulation uses 16 to stay short.
module baud_gen #(
    parameter CLKS_PER_BIT = 16
)(
    input      clk,
    input      rst_n,
    input      en,
    output reg tick
);
    reg [15:0] cnt;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt  <= 0;
            tick <= 0;
        end else if (!en) begin
            cnt  <= 0;
            tick <= 0;
        end else if (cnt == CLKS_PER_BIT-1) begin
            cnt  <= 0;
            tick <= 1;
        end else begin
            cnt  <= cnt + 1;
            tick <= 0;
        end
    end
endmodule
