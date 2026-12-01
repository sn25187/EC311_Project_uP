`timescale 1ns / 1ps

module ROM(
    input clk,
    input reset,
    input [2:0] phase,      // already muxed (loader or CPU) in Topsheet
    input [3:0] dataIn,
    input writeEnable,      // 1 = loader is writing, 0 = CPU is reading

    output reg outputEnable,
    output reg [3:0] dataOut
);
    localparam PH_A1 = 0,
               PH_A2 = 1,
               PH_A3 = 2,
               PH_M1 = 3,
               PH_M2 = 4;

    reg [11:0] accessAddress;
    reg [3:0]  memHi [0:4095];   // bits [7:4] of each byte (OPR)
    reg [3:0]  memLo [0:4095];   // bits [3:0] of each byte (OPA)

    integer k;
    initial begin
        for (k = 0; k < 4096; k = k + 1) begin
            memHi[k] = 4'h0;
            memLo[k] = 4'h0;
        end
    end

    always @(posedge clk) begin
        if (reset) begin
            accessAddress <= 0;
        end
        else begin
            case (phase)
                PH_A1: accessAddress[3:0]  <= dataIn;
                PH_A2: accessAddress[7:4]  <= dataIn;
                PH_A3: accessAddress[11:8] <= dataIn;
                PH_M1: if (writeEnable) memHi[accessAddress] <= dataIn;
                PH_M2: if (writeEnable) memLo[accessAddress] <= dataIn;
                default: ;
            endcase
        end
    end

    always @(*) begin
        outputEnable = 0;
        dataOut = 0;
        if (!reset && !writeEnable) begin
            case (phase)
                PH_M1: begin outputEnable = 1; dataOut = memHi[accessAddress]; end
                PH_M2: begin outputEnable = 1; dataOut = memLo[accessAddress]; end
                default: ;
            endcase
        end
    end
endmodule