`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/30/2026 10:33:36 AM
// Design Name: 
// Module Name: ROM_Chip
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
module ROM_Chip #(
    parameter [3:0] identity = 4'b0000,
    parameter [3:0] IO_DIR = 4'b0000   // per pin: 1 = input, 0 = output
    //parameter       INIT_FILE = "prog.hex" // full 4096-byte image
)(
    input clk,
    input reset,
    input CM_ROM, //When high from SRC command, allows IO selection
    input [2:0] phase,

    input [3:0] dataIn,
    output reg [3:0] dataOut,
    output reg dataOE, // 1 = this chip is driving the output

    input  [3:0] ioIn, // external pins (used where IO_DIR = 1)
    output [3:0] ioOut // external pins (used where IO_DIR = 0)
);
    localparam PH_A1 = 0, 
               PH_A2 = 1, 
               PH_A3 = 2, 
               PH_M1 = 3,
               PH_M2 = 4, 
               PH_X1 = 5, 
               PH_X2 = 6, 
               PH_X3 = 7;

    localparam OPR_IO  = 4'hE;
    localparam OPA_WRR = 4'h2;
    localparam OPA_RDR = 4'hA;

    // ---------- ROM contents: 256 x 8 bits ----------
    reg [7:0] memoryCell [0:255];
//    reg [7:0] image [0:4095];
//    integer i;
//    initial begin
//        $readmemh(INIT_FILE, image);
//        for (i = 0; i < 256; i = i + 1)
//            memoryCell[i] = image[{identity, 8'h00} + i];
//    end

    // ---------- State ----------
    reg [7:0] accessAddress;
    reg selectedROM; // A3 matched: supply the instruction
    reg selectedIO; // last SRC matched: target of WRR/RDR
    reg [3:0] operator, oprand;
    reg ioInstr; // CM_ROM was high in M2
    reg [3:0] ioFlipFlop; // output latch

    wire isWRR = ioInstr && selectedIO && opr == OPR_IO && opa == OPA_WRR;
    wire isRDR = ioInstr && selectedIO && opr == OPR_IO && opa == OPA_RDR;

    always @(posedge clk) begin
        if (reset) begin
            accessAddress <= 8'h00;
            selectedROM <= 1'b0;
            selectedIO <= 1'b0;
            operator <= 4'h0;
            operand <= 4'h0;
            ioInstr <= 1'b0;
            ioFlipFlop <= 4'h0;
        end else begin
            case (phase)
                PH_A1: accessAddress[3:0] <= dataIn;
                PH_A2: accessAddress[7:4] <= dataIn;
                PH_A3: selectedROM <= (dataIn == identity);

                PH_M1: opr <= dataIn;
                PH_M2: begin
                    operand <= dataIn;
                    ioInstr <= CM_ROM;
                end

                PH_X2: begin
                    if (CM_ROM)// SRC address, high nibble
                        selectedIO <= (dataIn == identity);
                    else if (isWRR)// WRR
                        ioFlipFlop <= dataIn;
                end
                default: ;
            endcase
        end
    end

    // ---------- Bus output (combinational) ----------
    always @* begin
        dataOut = 4'h0;
        dataOE  = 1'b0;
        case (phase)
            PH_M1: if (selectedROM) begin
                dataOE  = 1'b1;
                dataOut = memoryCell[accessAddress][7:4];   // OPR
            end
            PH_M2: if (selectedROM) begin
                dataOE  = 1'b1;
                dataOut = memoryCell[accessAddress][3:0];   // OPA
            end
            PH_X2: if (isRDR) begin
                dataOE  = 1'b1;
                dataOut = ioIn & IO_DIR;                    // RDR
            end
            default: ;
        endcase
    end

    assign ioOut = ioFlipFlop & ~IO_DIR;   // only driven on output pins
endmodule