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
input [3:0] opcode,
input [3:0] acc, //accumulator
input [3:0] treg, //temporary register
input c_in,

output reg [3:0] result,
output reg c_out
    );
    localparam [3:0]
    OP_ADD = 4'd0,  OP_SUB = 4'd1,  OP_INC = 4'd2,  OP_IAC = 4'd3,
    OP_DAC = 4'd4,  OP_CMA = 4'd5,  OP_CMC = 4'd6,  OP_STC = 4'd7,
    OP_CLC = 4'd8,  OP_CLB = 4'd9,  OP_RAL = 4'd10, OP_RAR = 4'd11,
    OP_TCC = 4'd12, OP_TCS = 4'd13, OP_DAA = 4'd14, OP_KBP = 4'd15;
    
    always @(*) begin
        result = acc;
        c_out = c_in;
        case(opcode)
        // REGISTER + RAM
            OP_ADD: begin {c_out,result} = acc + treg +c_in; end
            OP_SUB: begin {c_out,result} = acc + {1'b0, ~treg} + {4'b0, ~c_in}; end
            OP_INC: begin 
                result = treg + 1;
                c_out = c_in;
            end
            
        // ACCUMULATOR
            OP_CLB: {c_out,result} = 5'b00000; //CLB
            OP_CLC: c_out = 1'b0; //CLC
                    
            OP_IAC: {c_out,result} = acc + 1; //IAC
            
            OP_CMC: begin result = acc; c_out = ~c_in; end //CMC
            OP_CMA: begin result = ~acc; c_out = c_in; end //CMA
            OP_RAL: begin result = {acc[2:0],c_in}; c_out = acc[3]; end //RAL
            OP_RAR: begin result = {c_in,acc[3:1]}; c_out = acc[0]; end //RAR
            OP_TCC: begin result = {3'b000,c_in}; c_out = 1'b0; end //TCC
            
            OP_DAC: begin //DAC
                {c_out,result} = {1'b0, acc} + 5'b01111; // a + -1
            end
            OP_TCS: begin //TCS 
                result = c_in ? 4'd10 : 4'd9;
                c_out = 1'b0;
            end
            
            OP_STC: begin result = acc; c_out = 1'b1; end //STC
            
            OP_DAA: begin //DAA 
                if (acc > 4'd9 || c_in) begin
                    {c_out,result} = {1'b0, acc} + 5'd6;
                    if(!c_out) c_out = c_in;
                end 
            end
            OP_KBP: begin //KBP
                case (acc)
                    4'b0000: begin result = 4'b0000; end
                    4'b0001: begin result = 4'b0001; end
                    4'b0010: begin result = 4'b0010; end
                    4'b0100: begin result = 4'b0011; end
                    4'b1000: begin result = 4'b0100; end
                    default: begin result = 4'b1111; end
               endcase
            end
        endcase
    end
endmodule