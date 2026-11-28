`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/26/2026 11:41:16 AM
// Design Name: 
// Module Name: Instruction_Decoder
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


module Instruction_Decoder(
    input [3:0] opr,
    input [3:0] opa,
    output reg two_word,     // JCN, FIM, JUN, JMS, ISZ
    output reg is_alu_op,
    output reg [3:0] alu_op,
    
    //ALU control lines
    
    //Accumulator control lines
    output reg accWriteEnable,
    output reg accOutputEnable,
    
    //Temporary Register control lines
    output reg tempRegWriteEnable,
    output reg tempRegOutputEnable,
        
    //Register File control lines
    output reg regFileWriteEnable,
    output reg regFileOutputEnable,
    
    //Program Stack control lines
    
    //Register File control lines
    
    //Flag flip flops control lines
    
    //control lines to be changed
    output reg reg_write,
    output reg carry_update,
    output reg pc_load,
    output reg stack_push,
    output reg stack_pop,
    output reg io_op
    // ...add as needed
);
    always @* begin
        // defaults: everything off (avoids latches)
        two_word = 0; is_alu_op = 0; alu_op = 0;
        reg_write = 0; acc_write = 0; carry_update = 0;
        pc_load = 0; stack_push = 0; stack_pop = 0; io_op = 0;

        case (opr)
            4'h0: ; // NOP
            4'h1: begin 
                two_word = 1; /* JCN */
            end
            4'h2: begin /* FIM (even opa, two_word) or SRC (odd opa) */
                two_word = ~opa[0]; 
            end
            4'h3: begin
                /* FIN (even) / JIN (odd) */
            end 
            4'h4: begin 
                two_word = 1; pc_load = 1; 
            end              // JUN
            4'h5: begin 
                two_word = 1; pc_load = 1; stack_push = 1; 
            end // JMS
            4'h6: begin
                ; // INC
            end
            4'h7: begin 
                two_word = 1;  // ISZ
            end                           
            4'h8: begin 
                ; // ADD
            end
            4'h9: begin 
                ; // SUB
            end
            4'hA: begin
                ; // LD
            end
            4'hB: begin
                ; // XCH
            end
            4'hC: begin 
                ; // BBL
            end
            4'hD: begin
                ; // LDM
            end
            4'hE: begin
                ; // I/O and RAM instructions (opa selects which)
            end
            4'hF: begin
                ; // accumulator group (opa selects which)
            end
            default: ;
        endcase
    end
endmodule
