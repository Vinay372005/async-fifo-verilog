`timescale 1ns/1ps
// UART transmitter: 1 start bit (0), 8 data bits (LSB first), 1 stop bit (1).
// Line stays 1 when idle. Pulse "start" for one clock to send "data".
module uart_tx #(
    parameter CLKS_PER_BIT = 16
)(
    input            clk,
    input            rst_n,
    input            start,
    input      [7:0] data,
    output reg       tx,
    output reg       busy
);
    localparam IDLE = 2'd0, START = 2'd1, DATA = 2'd2, STOP = 2'd3;

    reg [1:0]  state;
    reg [15:0] cnt;
    reg [2:0]  bit_idx;
    reg [7:0]  shreg;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state   <= IDLE;
            tx      <= 1'b1;
            busy    <= 1'b0;
            cnt     <= 0;
            bit_idx <= 0;
            shreg   <= 0;
        end else begin
            case (state)
                IDLE: begin
                    tx      <= 1'b1;
                    busy    <= 1'b0;
                    cnt     <= 0;
                    bit_idx <= 0;
                    if (start) begin
                        shreg <= data;
                        busy  <= 1'b1;
                        tx    <= 1'b0;          // start bit
                        state <= START;
                    end
                end
                START: begin
                    if (cnt == CLKS_PER_BIT-1) begin
                        cnt   <= 0;
                        tx    <= shreg[0];       // first data bit
                        state <= DATA;
                    end else
                        cnt <= cnt + 1;
                end
                DATA: begin
                    if (cnt == CLKS_PER_BIT-1) begin
                        cnt <= 0;
                        if (bit_idx == 7) begin
                            tx    <= 1'b1;       // stop bit
                            state <= STOP;
                        end else begin
                            bit_idx <= bit_idx + 1;
                            tx      <= shreg[bit_idx + 1];
                        end
                    end else
                        cnt <= cnt + 1;
                end
                STOP: begin
                    if (cnt == CLKS_PER_BIT-1) begin
                        cnt   <= 0;
                        busy  <= 1'b0;
                        state <= IDLE;
                    end else
                        cnt <= cnt + 1;
                end
            endcase
        end
    end
endmodule
