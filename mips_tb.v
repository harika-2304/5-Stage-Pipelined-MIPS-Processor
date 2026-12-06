
`timescale 1ns/1ps

module mips_tb;

    reg clk;
    reg reset;

    mips_top uut (
        .clk(clk),
        .reset(reset)
    );

    // Clock generation
    always #5 clk = ~clk;

    initial begin
        clk = 0;
        reset = 1;

        #10;
        reset = 0;

        // Run processor for some clock cycles
        #200;
        $display("R1 = %d", uut.registers[1]);
$display("R2 = %d", uut.registers[2]);
$display("R3 = %d", uut.registers[3]);
$display("R4 = %0d", $signed(uut.registers[4]));
$display("R5 = %d", uut.registers[5]);
$display("R6 = %d", uut.registers[6]);
$display("R7 = %d", uut.registers[7]);
$display("R8 = %d", uut.registers[8]);

$display("Memory[0] = %d", uut.data_memory[0]);
        $display("MIPS Processor Simulation Completed");
        $finish;
    end

    initial begin
        $dumpfile("mips.vcd");
        $dumpvars(0, uut);
    end

endmodule
