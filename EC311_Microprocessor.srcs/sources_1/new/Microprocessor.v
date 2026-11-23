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
    input reset,
    input test,
    output romAddress,
    output [3:0] ramAddress,
    inout [3:0] data
    );
    ALU LogicUnit();
    Control_Unit ControlUnit();
    Register_File RegisterFile();
endmodule
