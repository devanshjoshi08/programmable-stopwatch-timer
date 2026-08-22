# ⏱ Programmable Stopwatch / Timer
### Four-Mode Count-Up and Count-Down Timer with Switch-Loaded Presets

---

## 📌 Project Overview

This project implements a programmable stopwatch and countdown timer in Verilog HDL, synthesized and deployed on a Digilent Basys 3 FPGA board. Time is shown across the four onboard seven-segment displays with 10 millisecond resolution, and the two push-buttons plus ten slide switches give full control over the operating mode, preset value, and start/stop/reset behavior.

Key features include:
- Four programmable modes selected by two switches (count up, count down, and preset versions of each)
- 10 ms display resolution driven by a tick generator instead of raw clock cycles
- BCD counting core with cascading carry and borrow across all four digits
- Switch-loaded seconds preset with per-digit clamping so invalid inputs cannot corrupt the count
- Automatic stop at the count limits (99.99 counting up, 00.00 counting down)
- Time-multiplexed seven-segment driver with a fixed decimal point between seconds and hundredths
- Button conditioning that turns each press into a single clean pulse
- FPGA deployment on a Digilent Basys 3 board with a pre-built bitstream included

---

## 🧠 Design Approach

The system follows a register-transfer-level methodology, split into small single-purpose modules so that each block does one job. `top_module` only wires the pieces together and performs no counting itself:

- A tick generator sets the pace of the count
- A counting core holds the time and advances it in the selected direction
- A display driver refreshes the four digits
- Two button conditioners clean up the raw push-button inputs

This separation keeps the counting logic readable and makes each block easy to test and reuse across all four modes.

---

## ⚙️ Implementation Logic

### Clock Divider (`clk_div`)
The Basys 3 supplies a 100 MHz clock, which is far too fast to count hundredths of a second directly. A 20-bit counter produces a one-cycle `tick` pulse every 1,000,000 clock cycles, which is once every 10 ms. This `tick` is the heartbeat of the whole design, so the counting core advances on ticks and never has to track raw clock edges.

### Counting Core (`stopwatch`)
This module holds the four BCD digits (`S1`, `S0`, `M1`, `M0`) and a single `run` flag. On each `tick`, when running, it increments or decrements the digits with cascading carry and borrow, so 9 rolls to 0 with a carry into the next digit and 0 rolls to 9 with a borrow. A single `up` signal derived from the mode select chooses the direction, which lets one block of logic serve both the stopwatch and the timer. The core also watches for the limits (99.99 counting up, 00.00 counting down) and clears `run` so the count parks at its endpoint instead of wrapping around.

### Display Driver (`display`)
The four seven-segment digits share one set of segment lines, so they are refreshed one at a time fast enough to look continuous. A free-running counter cycles the active-low digit enable through the four positions, and a lookup table converts the current BCD digit into its seven-segment pattern. The decimal point is lit only on the ones-of-seconds digit, giving the `SS.HH` format.

### Button Conditioning (`debouncer`)
Mechanical buttons bounce, and the raw signal would register one press as many. Each button is sampled through a short shift register that emits a single one-cycle pulse on a clean rising edge. Those pulses, not the raw button lines, drive the start/stop and reset logic.

---

## 🔢 Operating Modes

Two switches (`sw[9:8]`) select the mode:

| Mode | Switches [9:8] | Behavior |
|------|----------------|----------|
| 0 | `00` | Count up from `00.00` toward `99.99`, then hold |
| 1 | `01` | Count down from `99.99` toward `00.00`, then hold |
| 2 | `10` | Count up starting from a switch-loaded seconds preset |
| 3 | `11` | Count down starting from a switch-loaded seconds preset |

In the two preset modes, eight switches load the starting seconds value: `sw[7:4]` set the tens digit and `sw[3:0]` set the ones digit. Each digit is clamped to a maximum of 9, so out-of-range switch settings are ignored rather than corrupting the count.

---

## 🖥 Display Format

The four digits read as `SS.HH`:
- The two left digits count whole seconds
- The two right digits count hundredths of a second, running 00 to 99 once per second before rolling the seconds over
- The decimal point sits between the two pairs

---

## 🎛 Controls

| Control | Function |
|---------|----------|
| Start / Stop button | Toggles counting on and off. If the count reaches its limit on its own, it stops and waits |
| Reset button | Reloads the initial value for the current mode. In the preset modes it reloads whatever the switches currently hold, so a new preset can be dialed in and applied at any time |
| Mode switches | Select one of the four modes |
| Preset switches | Set the starting seconds value used in the preset modes |

---

## 🔌 Module Interface

### Inputs
| Signal | Description |
|--------|-------------|
| `clk` | 100 MHz system clock (divided to a 10 ms tick internally) |
| `btnS` | Start / stop button |
| `btnL` | Reset button |
| `sw[9:8]` | Mode select |
| `sw[7:4]` | Preset tens digit (seconds) |
| `sw[3:0]` | Preset ones digit (seconds) |

### Outputs
| Signal | Description |
|--------|-------------|
| `sseg[6:0]` | Seven-segment segment lines (active low) |
| `dp` | Decimal point |
| `an[3:0]` | Seven-segment digit enables (active low) |

---

## 🧩 FPGA Implementation

The design is fully synthesizable and has been deployed on:
- Digilent Basys 3 FPGA Board (Xilinx Artix-7, XC7A35T)

### Pin Mapping
| Function | Basys 3 resource |
|----------|------------------|
| System clock (100 MHz) | W5 |
| Start / stop (`btnS`) | U18 (center button) |
| Reset (`btnL`) | T18 (top button) |
| Mode + preset switches (`sw[9:0]`) | V17 through T3 |
| Seven-segment segments (`sseg[6:0]`) | W7, W6, U8, V8, U5, V5, U7 |
| Decimal point (`dp`) | V7 |
| Digit enables (`an[3:0]`) | U2, U4, V4, W4 |

All I/O uses the LVCMOS33 standard.

### Pre-Built Bitstream
A ready-to-program bitstream (`bitstream/stopwatch_timer.bit`) is included. You can load it directly onto a Basys 3 board through the Vivado Hardware Manager without running synthesis or implementation yourself.

---

## 📐 FPGA Constraints File (XDC)

The XDC file (`constraints/basys3.xdc`) maps the Verilog design to the physical FPGA:
- 100 MHz clock (W5) with a 10 ns period constraint
- 10 slide switches (2 for mode, 8 for the preset value)
- 2 push-buttons for start/stop and reset
- Seven-segment segment lines, decimal point, and digit enables

All I/O uses the LVCMOS33 standard.

---

## 🚀 Getting Started

### Build in Vivado
1. Open Vivado and create a project targeting the Basys 3 (`xc7a35tcpg236-1`)
2. Add `src/top_module.v` as a design source and `constraints/basys3.xdc` as a constraint file
3. Run Synthesis, then Implementation, then Generate Bitstream
4. Connect the Basys 3 over USB and program it from the Hardware Manager

### Run Directly
To skip the build, program `bitstream/stopwatch_timer.bit` onto the board through the Hardware Manager.

### Using the Board
1. Set the mode switches
2. For a preset mode, set the eight preset switches, then press Reset to load them
3. Press Start/Stop to begin, and use Reset to reload at any time

---

## 📂 Repository Layout

```
src/            top_module.v          Verilog source (all modules)
constraints/    basys3.xdc            Basys 3 pin and clock constraints
bitstream/      stopwatch_timer.bit   Pre-built bitstream
```

---

## 👨‍💻 Author

**Devansh Joshi** - [GitHub](https://github.com/devanshjoshi08)
