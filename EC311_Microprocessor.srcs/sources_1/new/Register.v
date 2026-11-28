`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/28/2026 02:33:24 PM
// Design Name: 
// Module Name: Register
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


module Register(
    input        clk,
    input        reset,
    input        writeEnable,
    input  [3:0] dataIn,         

    output [3:0] dataOut         
);
    reg [3:0] storedData;

    always @(posedge clk) begin
        if (reset)
            storedData <= 4'b0000;
        else if (writeEnable)
            storedData <= dataIn;
    end

    assign dataOut = storedData;
endmodule
