`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/25/2026 02:03:45 PM
// Design Name: 
// Module Name: Timing_Generator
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
module Timing_Generator (
    input  wire clk,
    input  wire rst,
    output reg [2:0] state,   // 0=A1 1=A2 2=A3 3=M1 4=M2 5=X1 6=X2 7=X3
    output wire sync
);
    localparam PH_A1 = 0, 
               PH_A2 = 1, 
               PH_A3 = 2, 
               PH_M1 = 3, 
               PH_M2 = 4, 
               PH_X1 = 5, 
               PH_X2 = 6, 
               PH_X3 = 7;

    always @(posedge clk) begin
        if (rst) state <= PH_A1;
        else     state <= state + 1;   
    end
    
    assign sync = (state == PH_X3);
endmodule
