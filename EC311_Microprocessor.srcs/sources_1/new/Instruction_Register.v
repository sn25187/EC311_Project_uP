`timescale 1ns / 1ps
// Instruction_Register: latches the opcode (M1) and operand (M2) of the FIRST
// machine cycle only. During the second cycle of a two-cycle instruction the
// registers hold their value, so the decoder still sees the original instruction.
module Instruction_Register(
    input clk,
    input reset,               // synchronous, active high: loads NOP
    input cycle,               // 0 = first machine cycle (load), 1 = second (hold)
    input [2:0] phase,
    input [3:0] dataBus,

    output reg [3:0] operator,
    output reg [3:0] operand
);
    localparam PH_M1 = 3,
               PH_M2 = 4;

    always @(posedge clk) begin
        if (reset) begin
            operator <= 4'h0;
            operand  <= 4'h0;
        end
        else if (!cycle) begin
            if (phase == PH_M1) operator <= dataBus;
            if (phase == PH_M2) operand  <= dataBus;
        end
    end
endmodule