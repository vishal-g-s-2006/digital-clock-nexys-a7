# Digital Clock using Nexys A7-100T FPGA

A 24-hour `HH.MM.SS` digital clock implemented in Verilog HDL for the Digilent
Nexys A7-100T (Artix-7 XC7A100T). It uses the board's **built-in 8-digit
multiplexed seven-segment display**; no external display is required.

## Features

- Onboard 100 MHz oscillator with a 1-second clock-enable pulse
- 24-hour timekeeping (`00.00.00` to `23.59.59`)
- Built-in seven-segment display multiplexing
- Two blinking decimal-point separators (toggle every second)
- Center-button reset
- Up/down buttons adjust hours; left/right buttons adjust minutes
- Button synchronizers, debounce filtering and one-pulse generation

## Button controls

The Nexys A7 push-button inputs are active-high.

| Button | Function |
|---|---|
| BTNC | Reset to `00:00:00` |
| BTNU | Increase hour |
| BTND | Decrease hour |
| BTNR | Increase minute |
| BTNL | Decrease minute |

Hours wrap between 00 and 23. Minutes wrap between 00 and 59.

## Display layout

AN0 is the rightmost digit. Six digits are used; AN6 and AN7 remain blank.

```text
AN7 AN6 AN5 AN4 AN3 AN2 AN1 AN0
 --  --  H10 H1  M10 M1  S10 S1
             .       .
             HH.MM.SS
```

The decimal points on the hour-units and minute-units digits blink together.
The board has decimal-point LEDs rather than dedicated colon segments, so the
visual separator is `.` rather than a literal colon.

## Files

```text
├── README.md
├── CHANGELOG.md
├── LICENSE
├── .gitignore
├── src/digital_clock.v
├── constraints/Nexys-A7-100T-Master.xdc
└── sim/tb_digital_clock.v
```

## Vivado build and programming

1. Create an RTL project in Vivado and select the Nexys A7-100T / `xc7a100tcsg324-1`.
2. Add `src/digital_clock.v` as a design source.
3. Add `constraints/Nexys-A7-100T-Master.xdc` as a constraints file.
4. Set `digital_clock` as the top module.
5. Run Synthesis, Implementation, then Generate Bitstream.
6. Connect and power the board using its USB-JTAG connector.
7. In Hardware Manager, choose **Open Target → Auto Connect**.
8. Select `xc7a100t_0`, choose **Program Device**, and select the generated bitstream.

## Simulation

Add both `src/digital_clock.v` and `sim/tb_digital_clock.v` to a Vivado
simulation set. The testbench overrides clock, debounce and scan parameters
with small values to make the simulation complete quickly.

## Timing

At 100 MHz, one second corresponds to 100,000,000 clock cycles. The display
scan advances every 100,000 cycles (1 ms per digit), refreshing the six-digit
display at approximately 166.7 frames per second.

## Limitations

- Time starts at `00:00:00` after reset and is not retained when power is removed.
- This is not a battery-backed real-time clock; accuracy depends on the onboard oscillator.
- The display shows dot separators using the decimal-point LEDs.

## Author

Vishal G S — Electronics and Communication Engineering


