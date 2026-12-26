<div align="center">

# ⏱️ Asynchronous FIFO in Verilog
### Safe data transfer between two clock domains using Gray-code pointers

![HDL](https://img.shields.io/badge/HDL-Verilog-blue)
![Simulator](https://img.shields.io/badge/Simulator-Icarus%20Verilog%2012-orange)
![Tests](https://img.shields.io/badge/Tests-All%20Passing-brightgreen)
![Topic](https://img.shields.io/badge/Topic-Clock%20Domain%20Crossing-purple)

</div>

---

## 📌 Overview

A **16 × 8-bit asynchronous FIFO** that moves data safely from a fast clock
to a slow clock (or the other way round), verified with a **self-checking
testbench** that covers the tricky corner cases.

> **Why it matters:** almost every chip has blocks running on different clocks.
> Passing data between them is one of the most common sources of silicon bugs.
> The async FIFO is the standard, industry-proven solution.

---

## 🧠 The problem and the solution

| ⚠️ Problem | ✅ Solution used |
|---|---|
| A binary pointer can flip many bits at once (`0111 → 1000`). Sampled mid-change by another clock, it can read as garbage (`1111`). | **Gray-code pointers**: only **one bit** changes per step, so the other side sees either the old or the new value, never garbage. |
| A flip-flop sampling a changing signal can go **metastable** (stuck between 0 and 1). | **2-flop synchronizers**: give the signal a full clock cycle to settle before it is used. |
| Read and write pointers are equal both when the FIFO is full **and** when it is empty. | **One extra pointer bit** records how many times each pointer has wrapped around. |

**Binary vs Gray (7 → 8):**

| Value | Binary | Gray | Bits changed |
|---|---|---|---|
| 7 | `0111` | `0100` | |
| 8 | `1000` | `1100` | Binary: **4** · Gray: **1** ✅ |

---

## 🏗️ Architecture

```mermaid
flowchart LR
  subgraph W["✍️ Write clock domain (wclk)"]
    WP["Write pointer<br/>binary + Gray"]
    FL{"FULL<br/>logic"}
  end
  subgraph R["📖 Read clock domain (rclk)"]
    RP["Read pointer<br/>binary + Gray"]
    EL{"EMPTY<br/>logic"}
  end
  MEM[("Dual-port memory<br/>16 × 8")]
  DIN(["din"]) --> MEM
  MEM --> DOUT(["dout"])
  WP -- "write address" --> MEM
  RP -- "read address" --> MEM
  WP -- "Gray pointer" --> S1["2-FF<br/>sync"] --> EL
  RP -- "Gray pointer" --> S2["2-FF<br/>sync"] --> FL
  RP --> EL
  WP --> FL
```

**How FULL and EMPTY are decided:**
- **EMPTY** (read side): `read Gray pointer == synced write Gray pointer`
- **FULL** (write side): `write Gray pointer == synced read Gray pointer with its top 2 bits inverted`
- Both flags are **pessimistic**: they use a pointer that is a few cycles old, so they may
  assert slightly early, but the FIFO **never overflows or underflows**.

---

## 🧪 Verification

A self-checking testbench prints `PASS` or `ERROR` by itself, with no need to read waveforms by eye.

| # | Test | What is checked | Result |
|---|---|---|---|
| 1 | 🚫 Read when empty | No data change, EMPTY stays high | ✅ |
| 2 | 🌊 20 writes into 16 entries | Exactly 16 accepted, FULL asserted, data intact | ✅ |
| 3 | ⚡ Reader faster than writer | All data arrives in order | ✅ |
| 4 | 🔄 Reset in the middle | FIFO clears, flags reset | ✅ |
| + | 🔀 100 MHz write / ~37 MHz read | 50 values streamed in order | ✅ |

```
Test 1 done: read when empty
Test 2 done: write when full
Test 3 done: reader faster than writer
Test 4 done: reset in the middle
ALL TESTS PASSED
```

### 📈 Waveform
![Waveform](waveform.png)

---

## 📁 Repository structure

```
async-fifo-verilog/
├── rtl/
│   ├── async_fifo.v     ← main design: asynchronous FIFO
│   ├── gray_sync.v      ← Gray-code counter + 2-flop synchronizer
│   └── sync_fifo.v      ← synchronous FIFO (first building block)
├── tb/
│   └── tb_async_fifo.v  ← self-checking corner-case testbench
└── README.md
```

---

## ▶️ How to run

**Option 1: Icarus Verilog (local)**
```bash
iverilog -o sim rtl/async_fifo.v tb/tb_async_fifo.v
vvp sim
gtkwave dump.vcd
```

**Option 2: EDA Playground (browser, no install)**
1. Paste `rtl/async_fifo.v` into the design panel and `tb/tb_async_fifo.v` into the testbench panel
2. Select **Icarus Verilog 12**, tick **Open EPWave after run**
3. Click **Run**

---

## 🪜 How it was built

```
Step 1  Synchronous FIFO          → memory, pointers, full/empty trick
Step 2  Gray counter + 2-FF sync  → safe clock domain crossing
Step 3  Asynchronous FIFO         → both combined, two clocks
Step 4  Corner-case testbench     → overflow, underflow, clock ratios, reset
```

---

## 💡 Interview questions this project answers

<details>
<summary><b>Why use Gray code for the pointers?</b></summary>

Only one bit changes per increment, so if the other clock samples the
pointer mid-change it gets either the old or the new value, never an
invalid mix of bits.
</details>

<details>
<summary><b>What is metastability and how do two flip-flops help?</b></summary>

When a flip-flop samples a signal exactly as it changes, its output can
hover between 0 and 1 for an unpredictable time. The second flip-flop
gives the first one a full clock cycle to settle, making failure extremely
unlikely.
</details>

<details>
<summary><b>How do you tell FULL from EMPTY when pointers match?</b></summary>

Each pointer has one extra MSB that toggles on every wrap-around.
Equal pointers including the MSB → empty. Equal address bits but a
different MSB → the writer is one lap ahead → full.
</details>

<details>
<summary><b>Why is the FULL check "top two bits inverted" in Gray code?</b></summary>

Adding one lap in binary flips only the MSB. After Gray conversion
(each bit XOR the next higher bit), that flip changes both the top bit and
the second-top bit, so a full FIFO shows the top two Gray bits inverted
and the rest equal.
</details>

<details>
<summary><b>Can FULL or EMPTY be wrong?</b></summary>

They can be <i>late to clear</i>, because the synchronized pointer is a few
cycles old. They are never wrong in the unsafe direction, so no data is
ever lost or read twice.
</details>

---

## 🛠️ Tools
Verilog · Icarus Verilog 12 · EPWave · EDA Playground

## 📚 Reference
C. E. Cummings, *"Simulation and Synthesis Techniques for Asynchronous FIFO Design,"* SNUG 2002.

<div align="center">

⭐ *If you found this useful, consider starring the repo!*

</div>
