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
    localparam [3:0]
        OP_ADD = 4'd0,  OP_SUB = 4'd1,  OP_INC = 4'd2,  OP_IAC = 4'd3,
        OP_DAC = 4'd4,  OP_CMA = 4'd5,  OP_CMC = 4'd6,  OP_STC = 4'd7,
        OP_CLC = 4'd8,  OP_CLB = 4'd9,  OP_RAL = 4'd10, OP_RAR = 4'd11,
        OP_TCC = 4'd12, OP_TCS = 4'd13, OP_DAA = 4'd14, OP_KBP = 4'd15;
        
    //Testbench values
    reg [3:0] opcode, acc, treg;
    reg c_in;
    wire [3:0] result;
    wire c_out;
    
    // expected values
    integer i,j,k;
    integer errors = 0;
    
    ALU alu_tb(.opcode(opcode),.acc(acc),.treg(treg),.c_in(c_in),.result(result),.c_out(c_out));
    
    task check; //use to compare alu result to confirmed results
        input [3:0] in_op, in_a, in_b;
        input in_c;
        input [3:0]eresult;
        input out_c;
        begin
            opcode=in_op; acc=in_a; treg=in_b; c_in=in_c;
            #1
            if (result !== eresult || c_out !== out_c) begin
                $display("FAIL ", in_op, in_a, in_b, eresult, out_c);
                errors = errors + 1;
            end
        end
    endtask
    
    
   initial begin
    //test aritmatic
    for (i = 0; i < 16; i = i + 1)  //accumulator
    for (j = 0; j < 16; j = j + 1)  //temp_reg
    for (k = 0; k < 2;  k = k + 1) begin    //c_in
        check(OP_ADD,i,j,k,(i + j + k),(i + j + k) >= 16);
        check(OP_SUB,i,j,k,(i - j - k),(i - j - k) >= 0); //carry = 1 means no borrow
        check(OP_INC,i,j,k,(j + 1),k); //carry should be unchanged
        check(OP_IAC,i,j,k,(i + 1),(i + 1) >= 16);
        check(OP_DAC,i,j,k,(i - 1),(i - 1) >= 0);
    end
    
    //manual testing for non aritmatic functions
    check(OP_CMA, 4'b1010, 4'b0000, 1, 4'b0101, 1);
    check(OP_CMA, 4'b1010, 4'b0000, 0, 4'b0101, 0);
    check(OP_CMC, 4'b1010, 4'b0000, 0, 4'b1010, 1);
    check(OP_CMC, 4'b1010, 4'b0000, 1, 4'b1010, 0);
    check(OP_STC, 4'b0101, 4'b0000, 0, 4'b0101, 1);
    check(OP_CLC, 4'b1010, 4'b0000, 1, 4'b1010, 0);
    check(OP_CLB, 4'b1010, 4'b0000, 1, 4'b0000, 0);
    
    check(OP_RAL, 4'b1010, 4'b0000, 1, 4'b0101, 1);
    check(OP_RAL, 4'b0111, 4'b0000, 0, 4'b1110, 0);
    check(OP_RAR, 4'b1010, 4'b0000, 1, 4'b1101, 0);
    check(OP_RAR, 4'b0001, 4'b0000, 0, 4'b0000, 1);

    check(OP_TCC, 4'b1010, 4'b0000, 1, 4'b0001, 0);
    check(OP_TCC, 4'b1010, 4'b0000, 0, 4'b0000, 0);
    check(OP_TCS, 4'b0000, 4'b0000, 0, 4'b1001, 0);
    check(OP_TCS, 4'b0000, 4'b0000, 1, 4'b1010, 0);

    check(OP_DAA, 4'b1111, 4'b0000, 1, 4'b0101, 1);
    check(OP_DAA, 4'b0101, 4'b0000, 1, 4'b1011, 1);
    check(OP_DAA, 4'b0101, 4'b0000, 0, 4'b0101, 0);

    check(OP_KBP, 4'b0000, 4'b0000, 0, 4'b0000, 0);
    check(OP_KBP, 4'b0001, 4'b0000, 0, 4'b0001, 0);
    check(OP_KBP, 4'b0010, 4'b0000, 1, 4'b0010, 1);
    check(OP_KBP, 4'b0100, 4'b0000, 0, 4'b0011, 0);
    check(OP_KBP, 4'b1000, 4'b0000, 1, 4'b0100, 1);
    check(OP_KBP, 4'b0101, 4'b0000, 0, 4'b1111, 0);

    
    if (errors == 0) $display("ALL TESTS PASSED");
    else             $display("%0d TESTS FAILED", errors);
    $finish;
    
    
    end
endmodule
