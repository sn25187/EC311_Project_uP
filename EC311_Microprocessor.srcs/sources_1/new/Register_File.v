`timescale 1ns / 1ps
// Register_File: the 4004's 16 index registers (R0-R15), each 4 bits wide.
module Register_File(
    input        clk,           // system clock
    input        reset,         // synchronous, active-high: clears all 16 registers
    input        writeEnable,   // store dataIn into the selected register
    input        outputEnable,  // put the selected register onto dataOut
    input  [3:0] select,        // which register (0-15)
    input  [3:0] dataIn,        // from the data bus (value to write)
    output [3:0] dataOut        // to the data bus (reads 0 when outputEnable is 0)
);

    // 4-to-16 write decoder gated by writeEnable: one-hot line per register.
    wire [15:0] weLine = writeEnable ? (16'b1 << select) : 16'b0;

    // Outputs of all 16 registers packed together; register i is bits [4*i+3 : 4*i].
    wire [63:0] flatQ;

    genvar i;
    generate
        for (i = 0; i < 16; i = i + 1) begin : REG_GEN
            Register r (
                .clk(clk),
                .reset(reset),
                .writeEnable(weLine[i]),
                .dataIn(dataIn),
                .dataOut(flatQ[4*i +: 4])
            );
        end
    endgenerate

    // 16-to-1 read mux gated by outputEnable. Drives 0 when disabled,
    // which is harmless on the AND-OR bus in Microprocessor.v.
    assign dataOut = outputEnable ? flatQ[4*select +: 4] : 4'b0000;
endmodule