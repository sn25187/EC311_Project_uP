`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/22/2026 07:36:04 PM
// Design Name: 
// Module Name: Microprocessor
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module Microprocessor(
    input clk,
    input cpuReset
    
    );
    //Internal data bus for data transmission
    wire [3:0] dataBus;
    
    //Write enable lines
    wire accWriteEnable, tempRegWriteEnable;
    
    //output lines
    wire [3:0] accData, tempRegData;
    
    Register accumulator(.clk(clk), .reset(cpuReset), 
                         .writeEnable(accWriteEnable), 
                         .dataIn(dataBus), .dataOut(accData));
    Register temporaryRegister(.clk(clk), .reset(cpuReset), 
                         .writeEnable(tempRegWriteEnable), 
                         .dataIn(dataBus), .dataOut(tempRegData));
    Instruction_Register instructionRegister(.clk(clk), . , .dataBus(dataBus), .operator(), .operand());
    ALU alu(.opcode(opcode), .a(acc), .b(b_operand),
                  .cin(cy), .result(alu_result), .cout(alu_cout));
endmodule
