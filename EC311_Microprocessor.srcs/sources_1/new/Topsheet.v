`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/22/2026 07:35:01 PM
// Design Name: 
// Module Name: Topsheet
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


module Topsheet(
    input clk,
    input reset,
    input UART_TXD_IN
    
    );
    
    ROM rom(.clk(clk), .reset(reset), 
            .phase(), .dataIn(), 
            .writeEnable(), .outputEnable(),
            .dataOut());
endmodule
