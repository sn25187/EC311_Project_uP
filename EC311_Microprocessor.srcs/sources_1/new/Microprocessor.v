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
    input cpuReset,
    input testPin, //JCN test input (active low, as on the 4004)
    
    input  [3:0] extDataIn,         // ROM/RAM data -> CPU
    output [3:0] extDataOut,        // CPU -> ROM/RAM (addresses, write data)
    output       extDataOutEnable,
    output [2:0] phase,             // to ROM/RAM
    output       sync,

    output       srcStrobe,         // X2/X3 of SRC: address nibbles on extDataOut
    output       dclStrobe,         // X2 of DCL: ACC on extDataOut
    output       ioStrobe,          // X1-X3 of RAM/ROM-port group
    output [3:0] ioCmd              // opa for the RAM/ROM-port group
    );
    //Internal data bus for data transmission
    wire [3:0] dataBus;
      
    //Accumulator lines
    wire accWriteEnable;
    wire accOutputEnable;
    wire [3:0] accData;
    
    //Temporary Register lines
    wire tempRegWriteEnable;
    wire tempRegOutputEnable;
    wire [3:0] tempRegData;
    
    //Instruction Register lines
    wire [3:0] operator, operand;
    
    //ALU lines
    wire [3:0] aluOp;
    wire [3:0] aluResult;
    wire aluCarryIn, aluCout, aluOutputEnable;
    
    //Program Stack lines
    wire programStackOutputEnable, incInhibit;
    wire [2:0] stackOperations;

    //Flag lines
    wire flagWrite, flagInput, flagOutput, flagOutputEnable;
    
    //Control Unit lines
    wire [2:0] instructionPhase;
    wire secondCycle;
    
    //External Buffer lines
    wire externalDataBufferInEnable;
    wire [3:0] externalDataBuffer;
    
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
    ALU alu(.opcode(opcode), .acc(accData), .treg(tempRegData),
            .cin(flagOutput), .result(aluResult), .cout(aluCout));
    
    //Program Stack instanstiation              
    Program_Stack programStack(.clk(clk), .phase(instructionPhase), 
                               .cycle(secondCycle), .reset(cpuReset),
                               .incInhibit(incInhibit), .operation(stackOperations), 
                               .dataIn(dataBus), .dataOut(programStackData), 
                               .outputEnable(programStackOutputEnable));              
     
     //Flag flip flip instantiation
     Flags flags(.clk(clk), .rst(cpuReset), .c_we(flagWrite), 
                 .c_in(flagInput), .c(flagOutput));
     
     //Control Unit instantiation

     assign dataBus = ({4{accOutputEnable}} & accData) |
                      ({4{tempRegOutputEnable}} & tempRegData) |
                      ({4{aluOutputEnable}} & aluResult) |
                      ({4{programStackOutputEnable}} & programStackData) |
                      ({4{flagOutputEnable}} & flagOutput) |
                      ({4{externalDataBufferInEnable}} & externalDataBuffer);
endmodule
