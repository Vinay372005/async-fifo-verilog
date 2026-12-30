`timescale 1ns/1ps
// UART receiver: finds the start bit, then reads each bit in its MIDDLE.
// valid     = 1-clock pulse when a good byte arrives
// frame_err = 1-clock pulse when the stop bit is 0 (bad frame)
module uart_rx #(
    parameter CLKS_PER_BIT = 16
)(
    input            clk,
    input            rst_n,
    input            rx,
    output reg [7:0] data,
    output reg       valid,
    output reg       frame_err
);
    localparam IDLE = 2'd0, START = 2'd1, DATA = 2'd2, STOP = 2'd3;

    // 2-flop synchronizer: rx comes from outside, so make it safe first
    reg rx_s1, rx_s2;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_s1 <= 1'b1;
            rx_s2 <= 1'b1;
        end else begin
            rx_s1 <= rx;
            rx_s2 <= rx_s1;
        end
    end

    reg [1:0]  state;
    reg [15:0] cnt;
    reg [2:0]  bit_idx;
    reg [7:0]  shreg;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= IDLE;
            cnt       <= 0;
            bit_idx   <= 0;
            shreg     <= 0;
            data      <= 0;
            valid     <= 1'b0;
            frame_err <= 1'b0;
        end else begin
            valid     <= 1'b0;
            frame_err <= 1'b0;
            case (state)
                IDLE: begin
                    cnt     <= 0;
                    bit_idx <= 0;
                    if (rx_s2 == 1'b0)          // falling edge = start bit
                        state <= START;
                end
                START: begin                    // go to the middle of the start bit
                    if (cnt == CLKS_PER_BIT/2-1) begin
                        cnt   <= 0;
                        state <= (rx_s2 == 1'b0) ? DATA : IDLE;  // still 0? real start. else noise
                    end else
                        cnt <= cnt + 1;
                end
                DATA: begin                     // read each bit in its middle
                    if (cnt == CLKS_PER_BIT-1) begin
                        cnt            <= 0;
                        shreg[bit_idx] <= rx_s2;
                        if (bit_idx == 7)
                            state <= STOP;
                        else
                            bit_idx <= bit_idx + 1;
                    end else
                        cnt <= cnt + 1;
                end
                STOP: begin
                    if (cnt == CLKS_PER_BIT-1) begin
                        cnt <= 0;
                        if (rx_s2 == 1'b1) begin
                            data  <= shreg;
                            valid <= 1'b1;
                        end else
                            frame_err <= 1'b1;
                        state <= IDLE;
                    end else
                        cnt <= cnt + 1;
                end
            endcase
        end
    end
endmodule
