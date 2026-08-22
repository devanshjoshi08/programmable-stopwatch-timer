# Programmable Stopwatch / Timer

A four-mode programmable stopwatch and countdown timer implemented in Verilog and deployed to a Digilent Basys3 FPGA board. Time is shown on the four onboard seven-segment displays with 10 millisecond resolution, and the two pushbuttons plus ten slide switches give full control over the mode, the preset value, and start/stop/reset behavior.

## What it does

The design drives the four seven-segment digits as `SS.HH`, where the two most significant digits count whole seconds and the two least significant digits count hundredths of a second. The lower pair runs through 00 to 99 exactly once per second before rolling the seconds digits over.

Two slide switches select one of four operating modes:

| Mode | Switches [9:8] | Behavior |
|------|----------------|----------|
| 0 | `00` | Count up from `00.00` toward `99.99`, then hold |
| 1 | `01` | Count down from `99.99` toward `00.00`, then hold |
| 2 | `10` | Count up starting from a preset seconds value |
| 3 | `11` | Count down starting from a preset seconds value |

In the two preset modes, eight additional switches load the starting seconds value. Switches [7:4] set the tens digit and switches [3:0] set the ones digit. Each digit is clamped to a maximum of 9 so that out-of-range switch settings cannot corrupt the count.

The two buttons behave the same in every mode:

- **Start / Stop** toggles counting on and off. If the count reaches its limit on its own, it stops and waits.
- **Reset** reloads the initial value for the current mode. In the preset modes, reset reloads whatever the switches currently hold, so a new preset can be dialed in and applied at any time.

## How it is built

The system follows a register-transfer-level design split into small single-purpose modules. `top_module` wires them together and does no counting itself.

### Clock divider

The Basys3 supplies a 100 MHz clock. A 20-bit counter (`clk_div`) produces a one-cycle `tick` pulse every 1,000,000 clock cycles, which is once every 10 milliseconds. This `tick` is the heartbeat that advances the count, so the counting logic stays clean and does not have to track raw clock cycles.

### Counting core

The `stopwatch` module holds the four BCD digits (`S1`, `S0`, `M1`, `M0`) and a `run` flag. On each `tick`, when running, it increments or decrements the digits with cascading carry and borrow across the digit boundaries, so 9 rolls to 0 with a carry into the next digit and 0 rolls to 9 with a borrow. A single `up` signal derived from the mode select chooses the counting direction and lets one block of logic serve both the stopwatch and timer behaviors. The module also detects the end points (`99.99` when counting up and `00.00` when counting down) and clears `run` so the count parks at its limit instead of wrapping around.

### Display multiplexing

The four seven-segment digits share one set of segment lines, so `display` refreshes them one at a time fast enough to look continuous. A free-running counter cycles the active-low anode select through the four digits, and a lookup table converts the current BCD digit into the seven-segment pattern. The decimal point is lit only on the digit that separates seconds from hundredths.

### Button conditioning

Mechanical buttons bounce, which would otherwise register a single press as many. Each button passes through a `debouncer` that samples the input through a short shift register and emits a single clean one-cycle pulse on a rising edge. Those pulses, not the raw button lines, drive the start/stop and reset logic.

## Hardware mapping

| Signal | Basys3 resource |
|--------|-----------------|
| `clk` | 100 MHz system clock |
| `btnS` | Center-column button, start / stop |
| `btnL` | Reset button |
| `sw[9:8]` | Mode select |
| `sw[7:4]` | Preset tens digit (seconds) |
| `sw[3:0]` | Preset ones digit (seconds) |
| `sseg[6:0]`, `dp` | Seven-segment segments and decimal point |
| `an[3:0]` | Seven-segment digit enables (active low) |

Full pin assignments are in [`constraints/basys3.xdc`](constraints/basys3.xdc).

## Repository layout

```
src/                top_module.v   Verilog source (all modules)
constraints/        basys3.xdc     Basys3 pin and clock constraints
bitstream/          stopwatch_timer.bit   Prebuilt bitstream
```

## Building and running

1. Open Xilinx Vivado and create a project targeting the Basys3 (`xc7a35tcpg236-1`).
2. Add `src/top_module.v` as a design source and `constraints/basys3.xdc` as a constraint file.
3. Run synthesis, implementation, and generate the bitstream.
4. Connect the Basys3 over USB and program the device from the Vivado hardware manager.

To skip the build and try it directly, program `bitstream/stopwatch_timer.bit` onto the board through the hardware manager.

Once programmed, set the mode switches, press Start/Stop to begin, and use Reset to reload. For the preset modes, set the eight preset switches first, then press Reset to load them.
