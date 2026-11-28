`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/10/2026 04:10:09 PM
// Design Name: 
// Module Name: ALU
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


module ALU(
input wire clk,
input wire rst,

input [7:0] opcode,
input [3:0] a,
input [3:0] b,
input c_in,

output reg [3:0] result,
output reg c_out
    );
    reg [4:0] tmp;
    
    always @(*) begin
        tmp = 5'b0;
        casez(opcode)
        // REGISTER
            8'b1000????: begin //ADD
                tmp = a + b +c_in;
                result = tmp[3:0]; 
                c_out = tmp[4];
            end
            8'b1001????: begin //SUB
                tmp = a + {1'b0, ~b} + {4'b0, ~c_in}; //to widen the bit  
                result = tmp[3:0]; 
                c_out = tmp[4];
            end
            8'b0110????: begin //INC
                tmp = b + 1;
                result = tmp[3:0]; 
                c_out = c_in;
            end
        // ACCUMULATOR
            8'HF0: begin result = 4'b0000; c_out = 1'b0; end //CLB
            8'HF1: begin result = a; c_out = 1'b0; end //CLC
            
            8'HF2: begin //IAC
                tmp = a + 1;
                result = tmp[3:0]; 
                c_out = tmp[4];
            end
            
            8'HF3: begin result = a; c_out = ~c_in; end //CMC
            8'HF4: begin result = ~a; c_out = c_in; end //CMA
            8'HF5: begin result = {a[2:0],c_in}; c_out = a[3]; end //RAL
            8'HF6: begin result = {c_in,a[3:1]}; c_out = a[0]; end //RAR
            8'HF7: begin result = {3'b000,c_in}; c_out = 1'b0; end //TCC
            
            8'HF8: begin //DAC
                tmp = {1'b0, a} + 4'b01111; // a + -1
                result = tmp[3:0]; 
                c_out = tmp[4];
            end
            8'HF9: begin //TCS 
                result = c_in ? 4'd10 : 4'd9;
                c_out = 1'b0;
            end
            
            8'HFA: begin result = a; c_out = 1'b1; end //STC
            
            8'HFB: begin //DAA 
                if (a > 4'd9 || c_in) begin
                    tmp = {1'b0, a} + 5'd6;
                    result = tmp[3:0];
                    c_out = tmp[4] ? 1'd1 : c_in;
                end 
            end
            8'HFC: begin //KBP
                c_out = c_in;
                case (a)
                    4'b0000: begin result = 4'b0000; end
                    4'b0001: begin result = 4'b0001; end
                    4'b0010: begin result = 4'b0010; end
                    4'b0100: begin result = 4'b0011; end
                    4'b1000: begin result = 4'b0100; end
                    default: begin result = 4'b1111; end
               endcase
            end
            
            
            default: begin
                result = a;
                c_out = c_in;
            end
        endcase
    end
endmodule
