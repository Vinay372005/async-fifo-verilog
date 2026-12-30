# UART Transmitter & Receiver in Verilog

![Verilog](https://img.shields.io/badge/HDL-Verilog-blue)
![Simulator](https://img.shields.io/badge/Sim-Icarus%20Verilog-orange)
![Tests](https://img.shields.io/badge/Loopback-20%2F20%20PASS-brightgreen)
![Frame](https://img.shields.io/badge/Frame-8N1-purple)

A simple, fully verified **UART** (8N1: 1 start bit, 8 data bits LSB first, 1 stop bit) written in Verilog.
It has a baud generator, a transmitter, a receiver with a 2-flop synchronizer and mid-bit sampling, and a loopback top for testing.

---

## Block diagram

```mermaid
flowchart LR
    A[tx_data + start] --> TX[uart_tx<br/>FSM: IDLE→START→DATA→STOP]
    TX -- line --> RX[uart_rx<br/>2-FF sync + mid-bit sampling]
    RX --> B[rx_data + rx_valid]
    RX --> C[frame_err]
    TX --> D[busy]
```

## UART frame (8N1)

```
 idle  start  b0  b1  b2  b3  b4  b5  b6  b7  stop  idle
 ‾‾‾‾‾\_____/‾‾‾\___/‾‾‾\___/‾‾‾\___/‾‾‾\___/‾‾‾‾‾‾‾‾‾‾‾
   1     0    D0  D1  D2  D3  D4  D5  D6  D7    1     1
```

- Idle line = **1**
- Start bit = **0** (tells the receiver "a byte is coming")
- 8 data bits, **LSB first**
- Stop bit = **1**
- One byte = **10 bits** = `10 × CLKS_PER_BIT` clocks

## Timing waveform (sending 0xA5)

![UART timing](docs/uart_timing.png)

The receiver reads each bit in its **middle** (green sample pulses). This gives the most safety against clock mismatch and noise.

---

## Files

| File | What it does |
|------|--------------|
| `rtl/baud_gen.v` | Makes a 1-clock `tick` every `CLKS_PER_BIT` clocks |
| `rtl/uart_tx.v` | Sends one byte: start bit, 8 data bits, stop bit |
| `rtl/uart_rx.v` | Receives one byte, with 2-FF synchronizer, mid-bit sampling, noise check and frame error |
| `rtl/uart_loopback.v` | Top level: TX output wired to RX input |
| `tb/tb_uart_loopback.v` | Sends 20 random bytes and checks each one |

## Parameters

| Parameter | Meaning | Simulation | Real board (100 MHz, 115200 baud) |
|-----------|---------|-----------|-----------------------------------|
| `CLKS_PER_BIT` | clock cycles per UART bit = f_clk / baud | 16 | 868 |

## Key design points

- **FSM** with 4 states (`IDLE`, `START`, `DATA`, `STOP`) in both TX and RX.
- **2-flop synchronizer** on `rx`, because the line comes from outside and is asynchronous to our clock.
- **Start-bit check**: RX waits half a bit; if the line is no longer 0, it was a glitch, so RX goes back to `IDLE`.
- **Mid-bit sampling**: after the half-bit wait, RX samples every `CLKS_PER_BIT` clocks, so each sample is in the middle of a bit.
- **Frame error**: if the stop bit is 0, `frame_err` pulses and the byte is thrown away.
- `busy` (TX) and `valid` (RX) give a simple handshake.

---

## How to run

### EDA Playground
1. Paste all `rtl/*.v` files into **design.sv**, and `tb/tb_uart_loopback.v` into **testbench.sv**.
2. Choose **Icarus Verilog 12.0**, and tick **Open EPWave after run**.
3. Click **Run**.

### Local (Icarus Verilog)
```bash
iverilog -g2012 -o sim rtl/*.v tb/tb_uart_loopback.v
vvp sim
gtkwave dump.vcd
```

## Results

The design was built and tested step by step:

| Step | Test | Result |
|------|------|--------|
| 1 | Baud generator: tick every 16 clocks | ✅ PASS |
| 2 | TX: sent A5, 3C, 81, checked mid-bit on the wire | ✅ PASS |
| 3 | RX: A5, 3C, 81, bad stop bit → `frame_err`, then recovery | ✅ PASS |
| 4 | Loopback: 20 random bytes | ✅ PASS (20/20) |

```
Byte 0: sent 24 -> got 24  OK
Byte 1: sent 81 -> got 81  OK
...
Byte 19: sent 77 -> got 77  OK
PASS: all 20 bytes received correctly
```

---

<details>
<summary><b>Interview Q&A on this design</b></summary>

**Q: Why sample in the middle of the bit?**
The edges of a bit can be noisy, and the two clocks are never exactly equal. The middle is the safest point.

**Q: Why a 2-flop synchronizer on rx?**
`rx` is asynchronous to our clock. One flop can go metastable; the second flop gives it time to settle.

**Q: What if the start bit is just a glitch?**
RX checks the line again at the middle of the start bit. If it is 1, RX ignores it and goes back to IDLE.

**Q: How much clock mismatch can UART handle?**
The error adds up over 10 bits. The sample must stay inside each bit, so roughly ±5% total, or about ±2–2.5% per side in practice.

**Q: Why LSB first?**
That is the UART standard. RX fills `shreg[0]` first, then `shreg[1]`, and so on.

**Q: Why is there no clock wire?**
Both sides agree on the baud rate before sending. The start bit's falling edge lets RX line up its timing.

**Q: What does a frame error mean?**
The stop bit was 0 instead of 1. This usually means a wrong baud rate, noise, or a break condition.

</details>

## Future work
- 16× oversampling with majority vote
- Parity bit (8E1 / 8O1)
- TX/RX FIFOs (can reuse my [async FIFO](https://github.com/Vinay372005/async-fifo-verilog))
- Run on an FPGA board and talk to a PC terminal
