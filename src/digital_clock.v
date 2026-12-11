`timescale 1ns / 1ps

// Top-level design for the Digilent Nexys A7-100T.
// The board's push buttons are active-high.
// SEG[0]..SEG[6] correspond to CA..CG and are active-low.
// AN[0]..AN[7] and DP are also active-low.

module digital_clock #(
    parameter integer CLK_HZ = 100_000_000,
    parameter integer DEBOUNCE_CYCLES = 2_000_000, // 20 ms at 100 MHz
    parameter integer SCAN_DIV = 100_000          // 1 ms per digit at 100 MHz
) (
    input  wire CLK100MHZ,
    input  wire BTNC,
    input  wire BTNU,
    input  wire BTND,
    input  wire BTNL,
    input  wire BTNR,
    output reg  [6:0] SEG,
    output reg  [7:0] AN,
    output reg        DP
);

    // Button event pulses (one CLK100MHZ cycle per valid press).
    wire hour_up_pulse;
    wire hour_down_pulse;
    wire minute_down_pulse;
    wire minute_up_pulse;

    button_one_pulse #(.DEBOUNCE_CYCLES(DEBOUNCE_CYCLES)) db_hour_up (
        .clk(CLK100MHZ), .reset(BTNC), .button_in(BTNU), .pulse_out(hour_up_pulse)
    );

    button_one_pulse #(.DEBOUNCE_CYCLES(DEBOUNCE_CYCLES)) db_hour_down (
        .clk(CLK100MHZ), .reset(BTNC), .button_in(BTND), .pulse_out(hour_down_pulse)
    );

    button_one_pulse #(.DEBOUNCE_CYCLES(DEBOUNCE_CYCLES)) db_minute_down (
        .clk(CLK100MHZ), .reset(BTNC), .button_in(BTNL), .pulse_out(minute_down_pulse)
    );

    button_one_pulse #(.DEBOUNCE_CYCLES(DEBOUNCE_CYCLES)) db_minute_up (
        .clk(CLK100MHZ), .reset(BTNC), .button_in(BTNR), .pulse_out(minute_up_pulse)
    );

    // Generate a one-clock-wide enable pulse once every second.
    reg [31:0] second_counter;
    reg        second_tick;

    always @(posedge CLK100MHZ) begin
        if (BTNC) begin
            second_counter <= 32'd0;
            second_tick    <= 1'b0;
        end else if (second_counter == CLK_HZ - 1) begin
            second_counter <= 32'd0;
            second_tick    <= 1'b1;
        end else begin
            second_counter <= second_counter + 1'b1;
            second_tick    <= 1'b0;
        end
    end

    // Time registers.
    reg [4:0] hours;
    reg [5:0] minutes;
    reg [5:0] seconds;

    always @(posedge CLK100MHZ) begin
        if (BTNC) begin
            hours   <= 5'd0;
            minutes <= 6'd0;
            seconds <= 6'd0;
        end else if (hour_up_pulse) begin
            hours <= (hours == 5'd23) ? 5'd0 : hours + 1'b1;
        end else if (hour_down_pulse) begin
            hours <= (hours == 5'd0) ? 5'd23 : hours - 1'b1;
        end else if (minute_up_pulse) begin
            minutes <= (minutes == 6'd59) ? 6'd0 : minutes + 1'b1;
        end else if (minute_down_pulse) begin
            minutes <= (minutes == 6'd0) ? 6'd59 : minutes - 1'b1;
        end else if (second_tick) begin
            if (seconds == 6'd59) begin
                seconds <= 6'd0;
                if (minutes == 6'd59) begin
                    minutes <= 6'd0;
                    hours <= (hours == 5'd23) ? 5'd0 : hours + 1'b1;
                end else begin
                    minutes <= minutes + 1'b1;
                end
            end else begin
                seconds <= seconds + 1'b1;
            end
        end
    end

    // Convert each time field into decimal digits.
    wire [3:0] hour_tens   = hours   / 10;
    wire [3:0] hour_units  = hours   % 10;
    wire [3:0] minute_tens = minutes / 10;
    wire [3:0] minute_units= minutes % 10;
    wire [3:0] second_tens = seconds / 10;
    wire [3:0] second_units= seconds % 10;

    // Scan the six used digits. At 100 MHz and SCAN_DIV=100000,
    // each digit is enabled for 1 ms; the six-digit frame is ~166.7 Hz.
    reg [31:0] scan_counter;
    reg [2:0]  digit_select;

    always @(posedge CLK100MHZ) begin
        if (BTNC) begin
            scan_counter <= 32'd0;
            digit_select <= 3'd0;
        end else if (scan_counter == SCAN_DIV - 1) begin
            scan_counter <= 32'd0;
            digit_select <= (digit_select == 3'd5) ? 3'd0 : digit_select + 1'b1;
        end else begin
            scan_counter <= scan_counter + 1'b1;
        end
    end

    // Multiplexed display. AN0 is the rightmost digit.
    // Decimal points on hour-units and minute-units provide separators.
    always @(*) begin
        AN  = 8'b11111111;
        SEG = 7'b1111111;
        DP  = 1'b1;

        case (digit_select)
            3'd0: begin // seconds units, AN0
                AN  = 8'b11111110;
                SEG = seven_seg(second_units);
            end
            3'd1: begin // seconds tens, AN1
                AN  = 8'b11111101;
                SEG = seven_seg(second_tens);
            end
            3'd2: begin // minutes units, AN2; decimal point separator
                AN  = 8'b11111011;
                SEG = seven_seg(minute_units);
                DP  = 1'b0;
            end
            3'd3: begin // minutes tens, AN3
                AN  = 8'b11110111;
                SEG = seven_seg(minute_tens);
            end
            3'd4: begin // hours units, AN4; decimal point separator
                AN  = 8'b11101111;
                SEG = seven_seg(hour_units);
                DP  = 1'b0;
            end
            3'd5: begin // hours tens, AN5
                AN  = 8'b11011111;
                SEG = seven_seg(hour_tens);
            end
            default: begin
                AN  = 8'b11111111;
                SEG = 7'b1111111;
                DP  = 1'b1;
            end
        endcase
    end

    // Active-low seven-segment decoder.
    // Bit order in SEG is {CG, CF, CE, CD, CC, CB, CA} by vector index;
    // this matches the Nexys A7 XDC mapping SEG[0]=CA through SEG[6]=CG.
    function [6:0] seven_seg;
        input [3:0] digit;
        begin
            case (digit)
                4'd0: seven_seg = 7'b1000000;
                4'd1: seven_seg = 7'b1111001;
                4'd2: seven_seg = 7'b0100100;
                4'd3: seven_seg = 7'b0110000;
                4'd4: seven_seg = 7'b0011001;
                4'd5: seven_seg = 7'b0010010;
                4'd6: seven_seg = 7'b0000010;
                4'd7: seven_seg = 7'b1111000;
                4'd8: seven_seg = 7'b0000000;
                4'd9: seven_seg = 7'b0010000;
                default: seven_seg = 7'b1111111;
            endcase
        end
    endfunction

endmodule


// Two-flop synchronizer + debounce filter + one-shot pulse.
// A pulse is generated once when a stable active-high button press is detected.
module button_one_pulse #(
    parameter integer DEBOUNCE_CYCLES = 2_000_000
) (
    input  wire clk,
    input  wire reset,
    input  wire button_in,
    output reg  pulse_out
);

    reg sync_ff1;
    reg sync_ff2;
    reg stable_state;
    reg [31:0] debounce_count;

    always @(posedge clk) begin
        if (reset) begin
            sync_ff1       <= 1'b0;
            sync_ff2       <= 1'b0;
            stable_state   <= 1'b0;
            debounce_count <= 32'd0;
            pulse_out      <= 1'b0;
        end else begin
            sync_ff1  <= button_in;
            sync_ff2  <= sync_ff1;
            pulse_out <= 1'b0;

            if (sync_ff2 == stable_state) begin
                debounce_count <= 32'd0;
            end else if (debounce_count >= DEBOUNCE_CYCLES - 1) begin
                stable_state   <= sync_ff2;
                debounce_count <= 32'd0;
                if (sync_ff2)
                    pulse_out <= 1'b1;
            end else begin
                debounce_count <= debounce_count + 1'b1;
            end
        end
    end

endmodule
