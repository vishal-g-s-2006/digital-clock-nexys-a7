`timescale 1ns / 1ps
module tb_digital_clock;
    reg CLK100MHZ = 0;
    reg BTNC = 1, BTNU = 0, BTND = 0, BTNL = 0, BTNR = 0;
    wire [6:0] SEG;
    wire [7:0] AN;
    wire DP;

    digital_clock #(
        .CLK_HZ(10),
        .DEBOUNCE_CYCLES(3),
        .SCAN_DIV(2)
    ) dut (
        .CLK100MHZ(CLK100MHZ),
        .BTNC(BTNC), .BTNU(BTNU), .BTND(BTND),
        .BTNL(BTNL), .BTNR(BTNR),
        .SEG(SEG), .AN(AN), .DP(DP)
    );

    always #5 CLK100MHZ = ~CLK100MHZ;

    initial begin
        $dumpfile("digital_clock.vcd");
        $dumpvars(0, tb_digital_clock);
        repeat (4) @(posedge CLK100MHZ);
        BTNC = 0;
        repeat (30) @(posedge CLK100MHZ);
        BTNU = 1;
        repeat (8) @(posedge CLK100MHZ);
        BTNU = 0;
        repeat (10) @(posedge CLK100MHZ);
        $display("Time = %02d:%02d:%02d", dut.hours, dut.minutes, dut.seconds);
        $finish;
    end
endmodule
