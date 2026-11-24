`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/23/2026 12:52:02 PM
// Design Name: 
// Module Name: Program_Stack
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


module Program_Stack(
    //Timing signals
    input clk,
    input [3:0] cycle,
    
    //Control signals
    input reset,
    input incrementUp,
    input incrementDown,
    input writeEnable, 
    
    //Data signal
    inout [3:0] dataLine
    );
    reg [2:0] stackPointer;
    reg [11:0] stack0;
    reg [11:0] stack1;
    reg [11:0] stack2;
    reg [11:0] stack3;
    
    reg [3:0] outputData;
    reg outputEnable;
        
    always@(posedge clk) begin
        if(reset) begin
            stackPointer = 0;
            stack0 = 0;
            stack1 = 0;
            stack2 = 0;
            stack3 = 0;   
        end
        else if(writeEnable) begin
            if(cycle == ) begin
            stackPointer = stackPointer + 1;
            
        end
    end
    //always block conditionally assigning output data based on selected stack and dataword
    always@(*) begin
        outputData = 4'bZ;
        case(stackPointer)
            0: begin
                if(cycle == 0) begin
                    outputData = stack0[11-:4];
                end
                if(cycle == 1) begin
                    outputData = stack0[7-:4];
                end
                if(cycle == 2) begin
                    outputData = stack0[3-:4];
                end
                else begin
                    outputData = 4'bZ;
                end   
            end
            1: begin
                if(cycle == 0) begin
                    outputData = stack1[11-:4];
                end
                if(cycle == 1) begin
                    outputData = stack1[7-:4];
                end
                if(cycle == 2) begin
                    outputData = stack1[3-:4];
                end
                else begin
                    outputData = 4'bZ;
                end   
            end
            2: begin
                if(cycle == 0) begin
                    outputData = stack2[11-:4];
                end 
                if(cycle == 1) begin
                    outputData = stack2[7-:4];
                end
                if(cycle == 2) begin
                    outputData = stack2[3-:4];
                end
                else begin
                    outputData = 4'bZ;
                end
            end
            3: begin
                if(cycle == 0) begin
                    outputData = stack3[11-:4];
                end
                if(cycle == 1) begin
                    outputData = stack3[7-:4];
                end
                if(cycle == 2) begin
                    outputData = stack3[3-:4];
                end
                else begin
                    outputData = 4'bZ;
                end
            end
        endcase
    end
    //If output enable, drive data onto dataLine,
    //else let the line float
    assign dataLine = (outputEnable)? outputData : 4'bZ;
endmodule
