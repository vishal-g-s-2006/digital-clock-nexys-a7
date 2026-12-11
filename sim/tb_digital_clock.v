`timescale 1ns / 1ps

module tb_digital_clock;

    reg CLK100MHZ = 1'b0;
    reg BTNC = 1'b1;
    reg BTNU = 1'b0;
    reg BTND = 1'b0;
    reg BTNL = 1'b0;
    reg BTNR = 1'b0;

    wire [6:0] SEG;
    wire [7:0] AN;
    wire DP;

    // Small parameter values make the test run quickly in simulation.
    digital_clock #(
        .CLK_HZ(10),
        .DEBOUNCE_CYCLES(3),
        .SCAN_DIV(2)
    ) dut (
        .CLK100MHZ(CLK100MHZ),
        .BTNC(BTNC),
        .BTNU(BTNU),
        .BTND(BTND),
        .BTNL(BTNL),
        .BTNR(BTNR),
        .SEG(SEG),
        .AN(AN),
        .DP(DP)
    );

    always #5 CLK100MHZ = ~CLK100MHZ;

    initial begin
        $dumpfile("digital_clock.vcd");
        $dumpvars(0, tb_digital_clock);

        // Hold reset for several clocks.
        repeat (4) @(posedge CLK100MHZ);
        BTNC = 1'b0;

        // Allow the seconds counter to advance in the accelerated simulation.
        repeat (25) @(posedge CLK100MHZ);

        // Press hour-up long enough to pass the debounce filter.
        BTNU = 1'b1;
        repeat (8) @(posedge CLK100MHZ);
        BTNU = 1'b0;
        repeat (5) @(posedge CLK100MHZ);

        $display("Simulation completed.");
        $display("Time registers: %0d:%0d:%0d",
                 dut.hours, dut.minutes, dut.seconds);

        $finish;
    end

endmodule
