`timescale 1ns / 1ps
// RAM_Chip: one Intel 4002.
//   4 registers x 16 data nibbles, 4 status nibbles per register, 4-bit output port.
// CHIP = chip number within a bank (0-3), BANK = bank number (0-3).
module RAM_Chip #(
    parameter [1:0] CHIP = 2'd0,
    parameter [1:0] BANK = 2'd0
)(
    input        clk,
    input        reset,          // synchronous, active high
    input  [2:0] phase,          // from the CPU

    input        srcStrobe,      // X2/X3 of SRC: address nibbles on dataIn
    input        dclStrobe,      // X2 of DCL: ACC on dataIn
    input        ioStrobe,       // X1-X3 of the RAM/ROM-port group (opcode E)
    input  [3:0] ioCmd,          // OPA of the E-group instruction

    input  [3:0] dataIn,         // shared external bus
    output reg [3:0] dataOut,    // 0 when not driving
    output reg       dataOE,     // 1 = this chip is driving the bus

    output [3:0] portOut         // WMP output port
);
    localparam PH_X2 = 6, PH_X3 = 7;

    // ---------- storage ----------
    reg [3:0] mem    [0:63];     // {register[1:0], character[3:0]}
    reg [3:0] status [0:15];     // {register[1:0], statusIndex[1:0]}
    integer k;
    initial begin
        for (k = 0; k < 64; k = k + 1) mem[k] = 4'h0;
        for (k = 0; k < 16; k = k + 1) status[k] = 4'h0;
    end

    // ---------- state ----------
    reg [2:0] bankReg;           // set by DCL (ACC[2:0])
    reg       chipMatch;         // last SRC addressed this chip
    reg [1:0] regSel;            // register chosen by SRC
    reg [3:0] charSel;           // character chosen by SRC
    reg [3:0] portReg;           // WMP output latch

    // Bank decode: DCL value 0 -> bank 0; bit 0/1/2 -> bank 1/2/3
    localparam integer BSH = (BANK == 0) ? 0 : (BANK - 1);
    wire bankHit = (BANK == 0) ? (bankReg == 3'b000) : bankReg[BSH];

    wire sel  = bankHit & chipMatch;
    wire doIO = ioStrobe & sel & (phase == PH_X2);

    // ---------- command decode ----------
    wire isWRM     = (ioCmd == 4'h0);
    wire isWMP     = (ioCmd == 4'h1);
    wire isWRSt    = (ioCmd[3:2] == 2'b01);                         // WR0-WR3 (4-7)
    wire isRdMem   = (ioCmd == 4'h8) | (ioCmd == 4'h9) | (ioCmd == 4'hB); // SBM RDM ADM
    wire isRdSt    = (ioCmd[3:2] == 2'b11);                         // RD0-RD3 (C-F)

    wire [5:0] memAddr = {regSel, charSel};
    wire [3:0] stAddr  = {regSel, ioCmd[1:0]};

    // ---------- control state (sampled at the clock edge ending the phase) ----------
    always @(posedge clk) begin
        if (reset) begin
            bankReg   <= 3'b000;
            chipMatch <= 1'b0;
            regSel    <= 2'b00;
            charSel   <= 4'h0;
            portReg   <= 4'h0;
        end else begin
            if (phase == PH_X2) begin
                if (dclStrobe)
                    bankReg <= dataIn[2:0];
                if (srcStrobe & bankHit) begin
                    chipMatch <= (dataIn[3:2] == CHIP);
                    regSel    <= dataIn[1:0];
                end
                if (doIO & isWMP)
                    portReg <= dataIn;
            end
            else if (phase == PH_X3) begin
                if (srcStrobe & bankHit)
                    charSel <= dataIn;
            end
        end
    end

    // ---------- memory writes ----------
    always @(posedge clk) begin
        if (!reset && doIO) begin
            if (isWRM)  mem[memAddr]    <= dataIn;
            if (isWRSt) status[stAddr]  <= dataIn;
        end
    end

    // ---------- reads: drive the bus at X2 ----------
    always @* begin
        dataOE  = doIO & (isRdMem | isRdSt);
        dataOut = 4'h0;
        if (dataOE) begin
            if (isRdMem) dataOut = mem[memAddr];
            else         dataOut = status[stAddr];
        end
    end

    assign portOut = portReg;
endmodule