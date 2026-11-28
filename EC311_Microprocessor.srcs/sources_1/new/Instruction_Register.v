`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/26/2026 11:42:17 AM
// Design Name: 
// Module Name: Instruction_Register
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
module Instruction_Register(
    input clk,
    input [2:0] phase,
    input [3:0] dataBus,
    
    output reg [3:0] operator,
    output reg [3:0] operand
    );
    localparam PH_M1 = 3, 
               PH_M2 = 4;
   
    always@(posedge clk) begin
        if(phase == PH_M1)
            operator <= dataBus;
        if(phase == PH_M2)
            operand <= dataBus;
    end
endmodule
