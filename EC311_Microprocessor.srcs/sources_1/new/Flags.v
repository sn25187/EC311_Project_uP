`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/28/2026 04:05:23 PM
// Design Name: 
// Module Name: Flags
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


module Flags(
    input clk,
    input rst,
    
    input cy_we,//carry write enable
    input cy_in,
    output reg cy
    );
    
    always @(posedge clk)
        if (rst) cy <= 1'b0;
        else if (cy_we) cy <= cy_in;
    
endmodule
