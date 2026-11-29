`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/28/2026 05:09:55 PM
// Design Name: 
// Module Name: ALU_tb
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


module ALU_tb(

    );
    //Testbench values
    reg [3:0] opcode;
    reg [3:0] acc;
    reg [3:0] treg;
    reg c_in;
    wire [3:0] result;
    wire c_out;
    // expected values
    integer e_result;
    integer i,j,k;
    
    ALU alu_tb(.opcode(opcode),.acc(acc),.treg(terg),.c_in(c_in),.result(result),.c_out(c_out));
    
    task test_arithmatic; //to test arithmatic
        input [7:0] in_op;
        input [3:0] in_a;
        input [3:0] in_b;
        input in_c;
        begin
        opcode=in_op;
        acc=in_a;
        treg=in_b;
        c_in=in_c;
        end
    endtask
   initial begin
    
    for (i = 0; i < 16; i = i + 1)
    for (j = 0; j < 16; j = j + 1)
    for (k = 0; k < 2;  k = k + 1) begin
        // ADD: plain integer addition
        opcode = 3'd0; acc = i; treg = j; c_in = k; #1;
        e_result = i + j + k;
        if (result !== (e_result % 16) || c_out !== (e_result >= 16))
            $display("FAIL ADD", i, j, k);

        // SUB: A - B - borrow, where borrow = cin
        opcode = 3'd1; #1;
        e_result = i - j - k;
        if (result !== ((e_result + 32) % 16) || c_out !== (e_result >= 0))
            $display("FAIL SUB", i, j, k);
    end
end
    
    
    
endmodule
