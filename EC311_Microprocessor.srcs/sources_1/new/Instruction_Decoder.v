`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date:
// Design Name: 
// Module Name: 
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
    input [3:0] operator, //latched in cycle 0, held through cycle 1
    input [3:0] operand,
    input cycle, //0 = first, 1 = second machine cycle

    output reg twoCycle, //JCN FIM FIN JIN JUN JMS ISZ (not cycle-qualified)

    //ALU
    output reg [3:0] alu_op,
    output reg aluOutputEnable,

    //Accumulator
    output reg accWriteEnable,
    output reg accOutputEnable,

    //Temporary register
    output reg tempRegWriteEnable,
    output reg tempRegOutputEnable,

    //Register file (address = operand, or pair address, built outside)
    output reg regFileWriteEnable,
    output reg regFileOutputEnable,
    output reg regPair,            // pair access: phase supplies the LSB
    output reg fin,                // FIN cycle 1 only: R0R1 goes out in A1/A2

    //Program stack
    output reg [2:0] stackOperations,
    output reg stackIncInhibit,   // FIN/JIN cycle 1 only
    output reg jcn,               // condition select (not seen by the stack)
    output reg isz,
    output reg romDataInhibit,    // JIN cycle 1: regfile drives M1/M2, not ROM

    //Flags
    output reg flagWrite,          // update carry

    //Misc
    output reg operandOutputEnable,    // operand -> bus (LDM, BBL)
    output reg src,                // SRC: pair -> RAM/ROM address
    output reg dcl,                // DCL: ACC -> RAM bank register
    output reg ioOp,               // RAM/ROM/IO group: send operand at X2, chips decode
    output reg wpm                 // WPM -> ROM writeEnable (leave unconnected for now)
);

    localparam [3:0]
        OP_ADD = 4'd0,  OP_SUB = 4'd1,  OP_INC = 4'd2,  OP_IAC = 4'd3,
        OP_DAC = 4'd4,  OP_CMA = 4'd5,  OP_CMC = 4'd6,  OP_STC = 4'd7,
        OP_CLC = 4'd8,  OP_CLB = 4'd9,  OP_RAL = 4'd10, OP_RAR = 4'd11,
        OP_TCC = 4'd12, OP_TCS = 4'd13, OP_DAA = 4'd14, OP_KBP = 4'd15;

    //Must match Program_Stack
    localparam [2:0]
        STK_NONE = 0,
        STK_JUN  = 1,
        STK_JMS  = 2,
        STK_BBL  = 3,
        STK_JLOW = 4;           // JCN, ISZ, JIN

    always @* begin
        // ---------- defaults: everything off ----------
        twoCycle = 0;
        alu_op = OP_ADD;
        aluOutputEnable = 0;
        accWriteEnable = 0;
        accOutputEnable = 0;
        tempRegWriteEnable = 0;
        tempRegOutputEnable = 0;
        regFileWriteEnable = 0;
        regFileOutputEnable = 0;
        regPair = 0;
        fin = 0;
        stackOperations = STK_NONE;
        stackIncInhibit = 0;
        jcn = 0;
        isz = 0;
        romDataInhibit = 0;
        flagWrite = 0;
        operandOutputEnable = 0;
        src = 0;
        dcl = 0;
        ioOp = 0;
        wpm = 0;

        case (operator)
            4'h0: ; // NOP

            4'h1: begin // JCN: jump taken -> stack replaces PC[7:0] in cycle 1
                twoCycle = 1;
                jcn = 1;
                stackOperations = STK_JLOW;
            end

            4'h2: begin
                regPair = 1;
                if (!operand[0]) begin // FIM Rp,data: cycle 1 writes pair at M1/M2 from ROM
                    twoCycle = 1;
                    regFileWriteEnable = cycle;
                end else begin     // SRC Rp: pair out at X2 (even) / X3 (odd)
                    regFileOutputEnable = 1;
                    src = 1;
                end
            end

            4'h3: begin
                twoCycle = 1;
                regPair = 1;
                if (!operand[0]) begin // FIN Rp
                    // cycle 1: A1/A2 R1,R0 -> ROM address; M1/M2 ROM byte -> Rp
                    fin = cycle;
                    regFileOutputEnable = cycle;
                    regFileWriteEnable = cycle;
                    stackIncInhibit = cycle;
                end else begin     // JIN Rp
                    // cycle 1: M1/M2 Rp -> stack PC[7:0]; ROM data ignored
                    stackOperations = STK_JLOW;
                    stackIncInhibit = cycle;
                    regFileOutputEnable = cycle;
                    romDataInhibit = cycle;
                end
            end

            4'h4: begin // JUN
                twoCycle = 1;
                stackOperations = STK_JUN;
            end

            4'h5: begin // JMS
                twoCycle        = 1;
                stackOperations = STK_JMS;
            end

            4'h6: begin // INC Rn (carry untouched)
                regFileOutputEnable = 1;   // X1: Rn -> temp
                tempRegWriteEnable = 1;
                alu_op = OP_INC;
                aluOutputEnable = 1;   // X2: temp+1 -> Rn
                regFileWriteEnable = 1;
            end

            4'h7: begin // ISZ Rn,addr: cycle 0 increments, cycle 1 jumps
                twoCycle = 1;
                isz = 1;
                stackOperations = STK_JLOW;
                if (!cycle) begin
                    regFileOutputEnable = 1;
                    tempRegWriteEnable = 1;
                    alu_op = OP_INC;
                    aluOutputEnable = 1;
                    regFileWriteEnable = 1;
                end
            end

            4'h8: begin // ADD Rn: ACC <- ACC + Rn + CY
                regFileOutputEnable = 1;   // Rn -> temp
                tempRegWriteEnable = 1;
                alu_op = OP_ADD;
                aluOutputEnable = 1;
                accWriteEnable = 1;
                flagWrite = 1;
            end

            4'h9: begin // SUB Rn: ACC <- ACC + ~Rn + ~CY
                regFileOutputEnable = 1;
                tempRegWriteEnable = 1;
                alu_op = OP_SUB;
                aluOutputEnable = 1;
                accWriteEnable = 1;
                flagWrite = 1;
            end

            4'hA: begin // LD Rn
                regFileOutputEnable = 1;
                accWriteEnable = 1;
            end

            4'hB: begin // XCH Rn: X1 Rn->temp, X2 ACC->Rn, X3 temp->ACC
                regFileOutputEnable = 1;
                tempRegWriteEnable = 1;
                accOutputEnable = 1;
                regFileWriteEnable = 1;
                tempRegOutputEnable = 1;
                accWriteEnable = 1;
            end

            4'hC: begin // BBL d: stack pops at M2, ACC <- d
                stackOperations = STK_BBL;
                operandOutputEnable = 1;
                accWriteEnable = 1;
            end

            4'hD: begin // LDM d
                operandOutputEnable = 1;
                accWriteEnable = 1;
            end

            4'hE: begin // RAM / ROM-port group: chips decode operand (sent at X2)
                ioOp = 1;
                case (operand)
                    // writes: ACC -> bus
                    4'h0, 4'h1, 4'h2,                 // WRM WMP WRR
                    4'h4, 4'h5, 4'h6, 4'h7:           // WR0-WR3
                        accOutputEnable = 1;
                    4'h3: begin                       // WPM
                        accOutputEnable = 1;
                        wpm = 1;
                    end
                    // reads: bus -> ACC
                    4'h9, 4'hA,                       // RDM RDR
                    4'hC, 4'hD, 4'hE, 4'hF:           // RD0-RD3
                        accWriteEnable = 1;
                    // arithmetic with RAM operand: bus -> temp -> ALU -> ACC
                    4'h8: begin                       // SBM
                        tempRegWriteEnable = 1;
                        alu_op = OP_SUB;
                        aluOutputEnable = 1;
                        accWriteEnable = 1;
                        flagWrite = 1;
                    end
                    4'hB: begin                       // ADM
                        tempRegWriteEnable = 1;
                        alu_op = OP_ADD;
                        aluOutputEnable = 1;
                        accWriteEnable = 1;
                        flagWrite = 1;
                    end
                    default: ;
                endcase
            end

            4'hF: begin // Accumulator group
                case (operand)
                    4'h0: begin 
                        alu_op = OP_CLB; 
                        aluOutputEnable = 1; 
                        accWriteEnable = 1; 
                        flagWrite = 1; 
                    end
                    4'h1: begin 
                        alu_op = OP_CLC; 
                        flagWrite = 1; 
                    end
                    4'h2: begin 
                        alu_op = OP_IAC; 
                        aluOutputEnable = 1; 
                        accWriteEnable = 1; 
                        flagWrite = 1; 
                    end
                    4'h3: begin 
                        alu_op = OP_CMC; 
                        flagWrite = 1; 
                    end
                    4'h4: begin 
                        alu_op = OP_CMA; 
                        aluOutputEnable = 1; 
                        accWriteEnable = 1;
                    end
                    4'h5: begin 
                        alu_op = OP_RAL; 
                        aluOutputEnable = 1; 
                        accWriteEnable = 1; 
                        flagWrite = 1; 
                    end
                    4'h6: begin 
                        alu_op = OP_RAR; 
                        aluOutputEnable = 1; 
                        accWriteEnable = 1; 
                        flagWrite = 1; 
                    end
                    4'h7: begin 
                        alu_op = OP_TCC; 
                        aluOutputEnable = 1; 
                        accWriteEnable = 1; 
                        flagWrite = 1; 
                    end
                    4'h8: begin 
                        alu_op = OP_DAC; 
                        aluOutputEnable = 1; 
                        accWriteEnable = 1; 
                        flagWrite = 1; 
                    end
                    4'h9: begin 
                        alu_op = OP_TCS; 
                        aluOutputEnable = 1; 
                        accWriteEnable = 1; 
                        flagWrite = 1; 
                    end
                    4'hA: begin 
                        alu_op = OP_STC;
                        flagWrite = 1; 
                    end
                    4'hB: begin 
                        alu_op = OP_DAA; 
                        aluOutputEnable = 1; 
                        accWriteEnable = 1; 
                        flagWrite = 1; 
                    end
                    4'hC: begin 
                        alu_op = OP_KBP; 
                        aluOutputEnable = 1; 
                        accWriteEnable = 1;
                    end
                    4'hD: begin 
                        dcl = 1; 
                        accOutputEnable = 1;
                    end
                    default: ;
                endcase
            end

            default: ;
        endcase
    end
endmodule