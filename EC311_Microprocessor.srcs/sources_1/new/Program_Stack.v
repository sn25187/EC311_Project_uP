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
    input [2:0] phase, //part of machine instruction cycle
    input cycle, //whether in first or second machine instruction cycle of operation
    
    //Control signals
    input reset,
    input inc_inhibit,  // 1 = skip the A3 increment (second cycle of JIN)  
      
    //Data signal
    input [2:0] op, //what operation is being run
    inout [3:0] dataLine //connection to the dataBus
    );
    
    // phases
    localparam PH_A1 = 3'd0, PH_A2 = 3'd1, PH_A3 = 3'd2,
               PH_M1 = 3'd3, PH_M2 = 3'd4;

    // operations
    localparam OP_NONE = 3'd0,
               OP_JUN  = 3'd1,   // 2-word: 12-bit jump
               OP_JMS  = 3'd2,   // 2-word: 12-bit call
               OP_BBL  = 3'd3,   // return
               OP_JLOW = 3'd4;   // JCN / ISZ (taken) / JIN: replace low 8 bits only
    
    reg [1:0] stackPointer;
    reg [11:0] stack [0:3];
    wire [1:0] nextStack = stackPointer + 1;
    wire [11:0] programCounter = stack[stackPointer];
    
    reg [3:0] outputData;
    wire outputEnable;
    
    reg [3:0] hiHold;          // parked address [11:8] from the first JUN/JMS word
        
    always@(posedge clk) begin
        if(reset) begin
            stackPointer <= 0;
            hiHold <= 0;
            stack[0] <= 0;
            stack[1] <= 0;
            stack[2] <= 0;
            stack[3] <= 0; 
        end
        else begin
            case(phase)        
                // PC increments after the address has gone out, every instruction cycle
                PH_A3: begin
                    if (!inc_inhibit) begin
                        stack[stackPointer] <= stack[stackPointer] + 12'd1;
                    end
                end
                // M1: second-cycle address bits [7:4]
                PH_M1: if (cycle == 1) begin
                    case (op)
                        OP_JUN: begin
                            stack[stackPointer][7:4] <= dataLine;
                            stack[stackPointer][11:8] <= hiHold;
                        end
                        OP_JMS: begin
                            stack[nextStack][7:4] <= dataLine;
                            stack[nextStack][11:8] <= hiHold;
                        end
                        OP_JLOW: stack[stackPointer][7:4] <= dataLine;   // page bits untouched
                        default: ;
                    endcase
                end
                // M2: first-cycle OPA / second-cycle address bits [3:0]
                PH_M2: begin
                    if (cycle == 0) begin
                        if (op == OP_JUN || op == OP_JMS)
                            hiHold <= dataLine; // address [11:8], parked
                        else if (op == OP_BBL)
                            stackPointer <= stackPointer - 2'd1; // return address already in place
                    end else begin
                        case (op)
                            OP_JUN:  stack[stackPointer][3:0] <= dataLine;
                            OP_JMS:  begin
                                stack[nextStack][3:0] <= dataLine;
                                stackPointer <= nextStack;   // commit the push last
                            end
                            OP_JLOW: stack[stackPointer][3:0] <= dataLine;
                            default: ;
                        endcase
                    end
                end
            endcase    
        end
    end
    //always block conditionally assigning output data based on selected stack and dataword
    always@(*) begin
        outputData = 4'bZ;
        case(phase)
            PH_A3: begin
                outputData = programCounter[11:8];
            end
            PH_A2: begin
                outputData = programCounter[7:4];
            end
            PH_A1: begin
                outputData = programCounter[3:0];
            end
            default: begin
                outputData = 4'bZ;
            end
        endcase
    end
    //If output enable, drive data onto dataLine,
    //else let the line float
    assign outputEnable = (phase == PH_A1) || (phase == PH_A2) || (phase == PH_A3);
    assign dataLine = (outputEnable)? outputData : 4'bZ;
endmodule