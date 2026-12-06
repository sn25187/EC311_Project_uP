`timescale 1ns / 1ps

module ROM(
    input clk,
    input reset,

    input [2:0] phase,
    input CM_ROM,        
    input [3:0] dataIn,
    input writeEnable, // loader write

    output reg outputEnable,
    output reg [3:0] dataOut,

    input [31:0] ioIn, // chips 0-7  : 8 ports x 4 bits (inputs)
    output [31:0] ioOut // chips 8-15 : 8 ports x 4 bits (outputs)
);

    localparam NUM_CHIPS = 16;
    localparam NUM_INPUT_CHIPS = 8; // chips below this are inputs, the rest outputs

    wire [NUM_CHIPS-1:0] chipOE;
    wire [NUM_CHIPS*4-1:0] chipDataOut;

    genvar i;
    generate
        for (i = 0; i < NUM_CHIPS; i = i + 1) begin : rom_chips
            localparam [3:0] ID  = i;
            localparam [3:0] DIR = (i < NUM_INPUT_CHIPS) ? 4'b1111 : 4'b0000;

            wire [3:0] chipIoIn;
            wire [3:0] chipIoOut;

            if (i < NUM_INPUT_CHIPS) begin : in_port
                assign chipIoIn = ioIn[4*i +: 4];
            end else begin : out_port
                assign chipIoIn = 4'b0000;
                assign ioOut[4*(i-NUM_INPUT_CHIPS) +: 4] = chipIoOut;
            end

            ROM_Chip #(
                .identity(ID),
                .IO_DIR  (DIR)
            ) chip (
                .clk         (clk),
                .reset       (reset),
                .CM_ROM      (CM_ROM),
                .writeEnable (writeEnable),
                .phase       (phase),
                .dataIn(write_en ? loader_out : extdataBus),
                .dataOut     (chipDataOut[4*i +: 4]),
                .dataOE      (chipOE[i]),
                .ioIn (chipIoIn),
                .ioOut (chipIoOut)
            );
        end
    endgenerate

    integer j;
    always @(*) begin
        outputEnable = |chipOE;
        dataOut      = 4'h0;
        for (j = 0; j < NUM_CHIPS; j = j + 1)
            dataOut = dataOut | chipDataOut[4*j +: 4];
    end
endmodule