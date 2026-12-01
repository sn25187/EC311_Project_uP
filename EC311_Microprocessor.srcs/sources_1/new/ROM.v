`timescale 1ns / 1ps

module ROM(
    input clk,
    input reset,
    input [2:0] lphase, //phase synced to the loader's; synced w/ top sheet
    input [2:0] cphase, // phase synced to the CPU's; synced w/ top sheet
    input [3:0] dataIn,
    input writeEnable,


    output reg outputEnable,
    output reg [3:0] dataOut
);

    reg [2:0] real_phase;

    always @(posedge clk) begin
        real_phase = (writeEnable)? lphase : cphase;
    end


// ===================================================================


    localparam PH_A1 = 0,
               PH_A2 = 1,
               PH_A3 = 2,
               PH_M1 = 3,
               PH_M2 = 4;

    reg [11:0] accessAddress;
    reg [7:0]  memoryCells [0:4095];

    always @(posedge clk) begin
        if (reset) begin
            accessAddress <= 0;
        end
        else begin
            case (phase)
                PH_A1: begin 
                    accessAddress[3:0] <= dataIn;
                end
                PH_A2: begin
                    accessAddress[7:4] <= dataIn;
                end
                PH_A3: begin
                    accessAddress[11:8] <= dataIn;
                end
                PH_M1: begin
                    if (writeEnable) begin
                        memoryCells[accessAddress][7:4] <= dataIn;
                    end
                end
                PH_M2: begin
                    if (writeEnable) begin
                        memoryCells[accessAddress][3:0] <= dataIn;
                    end
                end
                default: ;
            endcase
        end
    end

    always @(*) begin
        outputEnable = 0;
        dataOut = 0;
        if (!reset && !writeEnable) begin
            case (phase)
                PH_M1: begin
                    outputEnable = 1;
                    dataOut = memoryCells[accessAddress][7:4];
                end
                PH_M2: begin
                    outputEnable = 1;
                    dataOut = memoryCells[accessAddress][3:0];
                end
                default: ;
            endcase
        end
    end
endmodule