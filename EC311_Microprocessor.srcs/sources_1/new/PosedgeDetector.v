`timescale 1ns / 1ps
module PosedgeDetector(
    input wire clk,
    input wire rst,
    input wire sig,
    
    output wire out
    );
    
    reg signal_previous; // previous version of the input signal
    
    always@(posedge clk) begin
        if (rst) begin
            signal_previous <= 1'b0;
        end else begin
            signal_previous <= sig;
        end
    end
    
    assign out = sig & ~signal_previous;
endmodule
