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
        result = a;
        c_out = c_in;
        casez(opcode)
        // REGISTER + RAM
            8'b1000????, 8'hEB: begin //ADD , ADM
                tmp = a + b +c_in;
                result = tmp[3:0]; 
                c_out = tmp[4];
            end
            8'b1001????, 8'hE8: begin //SUB , SBM
                tmp = a + {1'b0, ~b} + {4'b0, ~c_in}; //to widen the bit  
                result = tmp[3:0]; 
                c_out = tmp[4];
            end
            8'b0110????, 8'b0111????: begin //INC , ISZ
                tmp = b + 1;
                result = tmp[3:0]; 
                c_out = c_in;
            end
        // ACCUMULATOR
            8'hF0: begin result = 4'b0000; c_out = 1'b0; end //CLB
            8'hF1: begin result = a; c_out = 1'b0; end //CLC
            
            8'hF2: begin //IAC
                tmp = a + 1;
                result = tmp[3:0]; 
                c_out = tmp[4];
            end
            
            8'hF3: begin result = a; c_out = ~c_in; end //CMC
            8'hF4: begin result = ~a; c_out = c_in; end //CMA
            8'hF5: begin result = {a[2:0],c_in}; c_out = a[3]; end //RAL
            8'hF6: begin result = {c_in,a[3:1]}; c_out = a[0]; end //RAR
            8'hF7: begin result = {3'b000,c_in}; c_out = 1'b0; end //TCC
            
            8'hF8: begin //DAC
                tmp = {1'b0, a} + 5'b01111; // a + -1
                result = tmp[3:0]; 
                c_out = tmp[4];
            end
            8'hF9: begin //TCS 
                result = c_in ? 4'd10 : 4'd9;
                c_out = 1'b0;
            end
            
            8'hFA: begin result = a; c_out = 1'b1; end //STC
            
            8'hFB: begin //DAA 
                if (a > 4'd9 || c_in) begin
                    tmp = {1'b0, a} + 5'd6;
                    result = tmp[3:0];
                    c_out = tmp[4] ? 1'd1 : c_in;
                end 
            end
            8'hFC: begin //KBP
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
