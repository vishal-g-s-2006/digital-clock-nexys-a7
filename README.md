# Digital Clock using Nexys A7-100T FPGA

A Verilog HDL digital clock for the Digilent Nexys A7-100T (Artix-7 XC7A100T).
It displays a 24-hour time value on the board's **built-in 8-digit multiplexed
seven-segment display**. Only six digits are used for `HH.MM.SS`; the decimal
points act as visual separators because the board does not provide dedicated
colon segments.

## Features

- 24-hour clock: `00.00.00` through `23.59.59`
- Uses the onboard 100 MHz oscillator
- Synchronous 1-second clock-enable pulse (does not create a second clock domain)
- Built-in seven-segment display multiplexing
- Center button reset
- Up/down buttons adjust hours
- Left/right buttons adjust minutes
- Button synchronizers, debounce and one-pulse generation
- No external display or components required

## Hardware

- Digilent Nexys A7-100T
- USB cable connected to the board's USB-JTAG connector
- Vivado (project was prepared for Vivado 2025.2)

## Push-button controls

The Nexys A7 push-button inputs are **active-high**: a pressed button reads `1`.

| Board button | FPGA port | Function |
|---|---|---|
| Center | `BTNC` | Reset time to 00:00:00 |
| Up | `BTNU` | Increment hours |
| Down | `BTND` | Decrement hours |
| Left | `BTNL` | Decrement minutes |
| Right | `BTNR` | Increment minutes |

Each adjustment wraps around its valid range. For example, hour 23 incremented
becomes 00, and minute 00 decremented becomes 59.

## Display arrangement

The display is multiplexed. The six used digits are arranged as follows:

```text
Left                                      Right
AN7 AN6 AN5 AN4 AN3 AN2 AN1 AN0
 --  --  H10 H1  M10 M1  S10 S1
             .       .
             HH.MM.SS
```

The decimal point on the hour-units and minute-units digits is used as a
separator. The two unused leftmost digits remain blank.

## Repository layout

```text
digital-clock-nexys-a7/
├── README.md
├── .gitignore
├── src/
│   └── digital_clock.v
├── constraints/
│   └── Nexys-A7-100T-Master.xdc
└── sim/
    └── tb_digital_clock.v
```

## Build in Vivado

1. Open Vivado and create an RTL project.
2. Select **Nexys A7-100T** / `xc7a100tcsg324-1` as the target board/part.
3. Add `src/digital_clock.v` as a design source.
4. Add `constraints/Nexys-A7-100T-Master.xdc` as a constraints file.
5. Set `digital_clock` as the top module.
6. Run **Synthesis**, then **Implementation**, then **Generate Bitstream**.
7. Connect and power the Nexys A7 using its USB-JTAG connector.
8. Open **Hardware Manager → Open Target → Auto Connect**.
9. Select `xc7a100t_0`, choose **Program Device**, and select the generated `.bit` file.

## Simulation

Add `src/digital_clock.v` and `sim/tb_digital_clock.v` to a Vivado simulation
set, then run behavioral simulation. The testbench overrides the clock,
debounce and scan parameters to keep simulation short.

## Timing notes

The 100 MHz input clock has a 10 ns period. The design counts 100,000,000
cycles to produce a one-cycle 1-second enable pulse. The display scan advances
every 100,000 input-clock cycles (1 ms per digit).

## Important notes

- The clock starts at `00.00.00` after reset. It is not a battery-backed clock
  and does not retain time when board power is removed.
- This is a basic FPGA clock, not a precision real-time clock. Accuracy depends
  on the onboard oscillator.
- The display's decimal points make dot separators (`HH.MM.SS`), not true
  two-dot colon symbols.
- The XDC file includes only the ports used by this design.


