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
      
    //Accumulator lines
    wire accWriteEnable;
    wire [3:0] accData;
    
    //Temporary Register lines
    wire tempRegWriteEnable;
    wire [3:0] tempRegData;
    
    //Instruction Register lines
    wire [3:0] operator, operand;
    
    //ALU lines
    wire [7:0] opcode = {operator, operand};
    wire [3:0] aluResult
    wire aluCarryIn, aluCout;
    
    //Program Stack lines
    wire programStackOutputEnable;
    
    //Control Unit lines
    wire [2:0] instructionPhase;
    wire secondCycle;
    
    //Accumulator instantiation
    Register accumulator(.clk(clk), .reset(cpuReset), 
                         .writeEnable(accWriteEnable), 
                         .dataIn(dataBus), .dataOut(accData));
    
    //Temporary Register instantiation                     
    Register temporaryRegister(.clk(clk), .reset(cpuReset), 
                         .writeEnable(tempRegWriteEnable), 
                         .dataIn(dataBus), .dataOut(tempRegData));
   
    //Instruction Register instantiation                     
    Instruction_Register instructionRegister(.clk(clk), .phase(instructionPhase), 
                                             .dataBus(dataBus), .operator(operator), 
                                             .operand(operand));

    //ALU instantiation
    ALU alu(.opcode(opcode), .a(accData), .b(tempRegData),
            .cin(aluCarryIn), .result(aluResult), .cout(aluCout));
    
    //Program Stack instanstiation              
    Program_Stack programStack(.clk(clk), .phase(instructionPhase), 
                               .cycle(secondCycle), .reset(cpuReset),
                               .incInhibit(), .operation(), .dataIn(), 
                               .dataOut(programStackData), .outputEnable(programStackOutputEnable));              
     
     //Control Unit instantiation
endmodule
