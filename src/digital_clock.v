`timescale 1ns / 1ps

module digital_clock #(
    parameter integer CLK_HZ = 100_000_000,
    parameter integer DEBOUNCE_CYCLES = 2_000_000,
    parameter integer SCAN_DIV = 100_000
) (
    input  wire CLK100MHZ,
    input  wire BTNC, BTNU, BTND, BTNL, BTNR,
    output reg  [6:0] SEG,
    output reg  [7:0] AN,
    output reg        DP
);

    wire hour_up, hour_down, minute_down, minute_up;

    button_one_pulse #(.DEBOUNCE_CYCLES(DEBOUNCE_CYCLES)) b_up_h
        (.clk(CLK100MHZ), .reset(BTNC), .button_in(BTNU), .pulse_out(hour_up));
    button_one_pulse #(.DEBOUNCE_CYCLES(DEBOUNCE_CYCLES)) b_down_h
        (.clk(CLK100MHZ), .reset(BTNC), .button_in(BTND), .pulse_out(hour_down));
    button_one_pulse #(.DEBOUNCE_CYCLES(DEBOUNCE_CYCLES)) b_down_m
        (.clk(CLK100MHZ), .reset(BTNC), .button_in(BTNL), .pulse_out(minute_down));
    button_one_pulse #(.DEBOUNCE_CYCLES(DEBOUNCE_CYCLES)) b_up_m
        (.clk(CLK100MHZ), .reset(BTNC), .button_in(BTNR), .pulse_out(minute_up));

    reg [31:0] second_counter;
    reg second_tick;

    always @(posedge CLK100MHZ) begin
        if (BTNC) begin
            second_counter <= 0;
            second_tick <= 0;
        end else if (second_counter == CLK_HZ - 1) begin
            second_counter <= 0;
            second_tick <= 1;
        end else begin
            second_counter <= second_counter + 1'b1;
            second_tick <= 0;
        end
    end

    // Blink the two decimal-point separators once per second.
    reg separator_on;
    always @(posedge CLK100MHZ) begin
        if (BTNC)
            separator_on <= 1'b1;
        else if (second_tick)
            separator_on <= ~separator_on;
    end

    reg [4:0] hours;
    reg [5:0] minutes, seconds;

    always @(posedge CLK100MHZ) begin
        if (BTNC) begin
            hours <= 0;
            minutes <= 0;
            seconds <= 0;
        end else if (hour_up) begin
            hours <= (hours == 23) ? 0 : hours + 1'b1;
        end else if (hour_down) begin
            hours <= (hours == 0) ? 23 : hours - 1'b1;
        end else if (minute_up) begin
            minutes <= (minutes == 59) ? 0 : minutes + 1'b1;
        end else if (minute_down) begin
            minutes <= (minutes == 0) ? 59 : minutes - 1'b1;
        end else if (second_tick) begin
            if (seconds == 59) begin
                seconds <= 0;
                if (minutes == 59) begin
                    minutes <= 0;
                    hours <= (hours == 23) ? 0 : hours + 1'b1;
                end else begin
                    minutes <= minutes + 1'b1;
                end
            end else begin
                seconds <= seconds + 1'b1;
            end
        end
    end

    wire [3:0] ht = hours / 10;
    wire [3:0] hu = hours % 10;
    wire [3:0] mt = minutes / 10;
    wire [3:0] mu = minutes % 10;
    wire [3:0] st = seconds / 10;
    wire [3:0] su = seconds % 10;

    reg [31:0] scan_counter;
    reg [2:0] digit_select;

    always @(posedge CLK100MHZ) begin
        if (BTNC) begin
            scan_counter <= 0;
            digit_select <= 0;
        end else if (scan_counter == SCAN_DIV - 1) begin
            scan_counter <= 0;
            digit_select <= (digit_select == 5) ? 0 : digit_select + 1'b1;
        end else begin
            scan_counter <= scan_counter + 1'b1;
        end
    end

    // AN0 is the rightmost digit. AN0..AN5 display SS, MM, HH.
    // The decimal points on the units digits are the blinking separators.
    always @(*) begin
        AN = 8'b11111111;
        SEG = 7'b1111111;
        DP = 1'b1;
        case (digit_select)
            0: begin AN = 8'b11111110; SEG = seven_seg(su); end
            1: begin AN = 8'b11111101; SEG = seven_seg(st); end
            2: begin
                AN = 8'b11111011; SEG = seven_seg(mu);
                DP = separator_on ? 1'b0 : 1'b1;
            end
            3: begin AN = 8'b11110111; SEG = seven_seg(mt); end
            4: begin
                AN = 8'b11101111; SEG = seven_seg(hu);
                DP = separator_on ? 1'b0 : 1'b1;
            end
            5: begin AN = 8'b11011111; SEG = seven_seg(ht); end
            default: begin AN = 8'b11111111; SEG = 7'b1111111; DP = 1'b1; end
        endcase
    end

    // Active-low segment encoding: {g,f,e,d,c,b,a}.
    function [6:0] seven_seg;
        input [3:0] digit;
        begin
            case (digit)
                0: seven_seg = 7'b1000000;
                1: seven_seg = 7'b1111001;
                2: seven_seg = 7'b0100100;
                3: seven_seg = 7'b0110000;
                4: seven_seg = 7'b0011001;
                5: seven_seg = 7'b0010010;
                6: seven_seg = 7'b0000010;
                7: seven_seg = 7'b1111000;
                8: seven_seg = 7'b0000000;
                9: seven_seg = 7'b0010000;
                default: seven_seg = 7'b1111111;
            endcase
        end
    endfunction

endmodule

// Synchronizer, debounce filter, and one-pulse generator for active-high buttons.
module button_one_pulse #(
    parameter integer DEBOUNCE_CYCLES = 2_000_000
) (
    input wire clk,
    input wire reset,
    input wire button_in,
    output reg pulse_out
);
    reg sync_ff1, sync_ff2, stable_state;
    reg [31:0] debounce_count;

    always @(posedge clk) begin
        if (reset) begin
            sync_ff1 <= 0;
            sync_ff2 <= 0;
            stable_state <= 0;
            debounce_count <= 0;
            pulse_out <= 0;
        end else begin
            sync_ff1 <= button_in;
            sync_ff2 <= sync_ff1;
            pulse_out <= 0;

            if (sync_ff2 == stable_state) begin
                debounce_count <= 0;
            end else if (debounce_count >= DEBOUNCE_CYCLES - 1) begin
                stable_state <= sync_ff2;
                debounce_count <= 0;
                if (sync_ff2)
                    pulse_out <= 1;
            end else begin
                debounce_count <= debounce_count + 1'b1;
            end
        end
    end
endmodule
