`timescale 1ns / 1ps
// RAM: NUM_BANKS banks x 4 chips of RAM_Chip. Outputs are ORed (unselected chips give 0).
module RAM #(
    parameter NUM_BANKS = 4          // 1 to 4
)(
    input        clk,
    input        reset,
    input  [2:0] phase,
    input        srcStrobe,
    input        dclStrobe,
    input        ioStrobe,
    input  [3:0] ioCmd,
    input  [3:0] dataIn,             // shared external bus
    output reg [3:0] dataOut,
    output reg       outputEnable,
    output [NUM_BANKS*16-1:0] portOut  // 4 bits per chip, chip n = bank*4 + chip
);
    localparam NCHIP = NUM_BANKS * 4;

    wire [3:0]       chipData [0:NCHIP-1];
    wire [NCHIP-1:0] chipOE;

    genvar b, c;
    generate
        for (b = 0; b < NUM_BANKS; b = b + 1) begin : BANKS
            for (c = 0; c < 4; c = c + 1) begin : CHIPS
                RAM_Chip #(.CHIP(c), .BANK(b)) chip (
                    .clk(clk), .reset(reset), .phase(phase),
                    .srcStrobe(srcStrobe), .dclStrobe(dclStrobe),
                    .ioStrobe(ioStrobe), .ioCmd(ioCmd),
                    .dataIn(dataIn),
                    .dataOut(chipData[b*4 + c]),
                    .dataOE(chipOE[b*4 + c]),
                    .portOut(portOut[(b*4 + c)*4 +: 4])
                );
            end
        end
    endgenerate

    integer n;
    always @* begin
        dataOut      = 4'h0;
        outputEnable = 1'b0;
        for (n = 0; n < NCHIP; n = n + 1) begin
            dataOut      = dataOut | chipData[n];
            outputEnable = outputEnable | chipOE[n];
        end
    end
endmodule