`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: Microprocessor
// Description: Intel 4004 CPU core. Contains the internal data bus, the
//              register-level modules, the decoder, and the phase gating.
//////////////////////////////////////////////////////////////////////////////////

module Microprocessor(
    input clk,
    input cpuReset,
    input testPin, //JCN test input (active low, as on the 4004)

    input  [3:0] extDataIn,         // ROM/RAM data -> CPU
    output [3:0] extDataOut,        // CPU -> ROM/RAM (PC address, SRC address, write data)
    output extDataOutEnable,        // 1 when the CPU (not a ROM/RAM chip) is driving the external bus
    output [2:0] phase,             // to ROM/RAM
    output sync,
    output cmROM,

    output srcStrobe,         // X2/X3 of SRC: address nibbles on extDataOut
    output dclStrobe,         // X2 of DCL: ACC on extDataOut
    output ioStrobe,          // X1-X3 of RAM/ROM-port group
    output [3:0] ioCmd        // opa for the RAM/ROM-port group
    );

    // =====================================================================
    // Wire declarations
    // =====================================================================

    //Internal data bus for data transmission
    wire [3:0] dataBus;

    //Accumulator lines
    wire accWriteEnable;
    wire accOutputEnable;
    wire [3:0] accData;

    //Temporary Register lines
    wire tempRegWriteEnable;
    wire tempRegOutputEnable;
    wire [3:0] tempRegData;

    //Instruction Register lines
    wire [3:0] operator, operand;

    //Register File lines
    wire [3:0] regFileData;          // data the register file drives onto the bus
    wire [3:0] regSelect;            // final 4-bit register address for Register_File
    wire regFileWriteEnable;         // phase-gated (see gating section)
    wire regFileOutputEnable;        // phase-gated (see gating section)
    wire regPair;                    // 1 = register PAIR access (FIM, SRC, FIN, JIN)
    wire fin;                        // 1 during FIN cycle 2: R1/R0 form the ROM address

    //ALU lines
    wire [3:0] aluOp;
    wire [3:0] aluResult;
    wire aluCout, aluOutputEnable;

    //Program Stack lines
    wire programStackOutputEnable, incInhibit;
    wire [2:0] dec_stackOperations;  // raw from decoder
    wire [2:0] stackOperations;      // after JCN/ISZ condition check
    wire [3:0] programStackData;

    //Flag lines
    wire flagWrite, flagInput, flagOutput, flagOutputEnable;

    //Control Unit lines
    wire [2:0] instructionPhase;
    wire secondCycle;

    //External Buffer lines
    wire externalDataBufferInEnable;
    wire [3:0] externalDataBuffer;

    //Operand-to-bus enable (LDM, BBL)
    wire operandOutputEnable;

    // =====================================================================
    // Phase names and one-bit phase flags
    // =====================================================================
    // Phase numbers from Timing_Generator (0=A1 1=A2 2=A3 3=M1 4=M2 5=X1 6=X2 7=X3)
    localparam PH_A1 = 0, PH_A2 = 1, PH_A3 = 2, PH_M1 = 3,
               PH_M2 = 4, PH_X1 = 5, PH_X2 = 6, PH_X3 = 7;

    // Must match Program_Stack / Instruction_Decoder
    localparam [2:0] STK_NONE = 3'd0;

    wire phA1 = (instructionPhase == PH_A1);
    wire phA2 = (instructionPhase == PH_A2);
    wire phM1 = (instructionPhase == PH_M1);
    wire phM2 = (instructionPhase == PH_M2);
    wire phX1 = (instructionPhase == PH_X1);
    wire phX2 = (instructionPhase == PH_X2);
    wire phX3 = (instructionPhase == PH_X3);

    // =====================================================================
    // Timing generator
    // =====================================================================
    Timing_Generator timingGenerator(.clk(clk), .rst(cpuReset),
                                     .state(instructionPhase),
                                     .sync(sync));
    assign phase = instructionPhase;      // output port to ROM/RAM

    // =====================================================================
    // Datapath module instantiations
    // =====================================================================

    //Accumulator instantiation
    Register accumulator(.clk(clk), .reset(cpuReset),
                         .writeEnable(accWriteEnable),
                         .dataIn(dataBus), .dataOut(accData));

    //Temporary Register instantiation
    Register temporaryRegister(.clk(clk), .reset(cpuReset),
                               .writeEnable(tempRegWriteEnable),
                               .dataIn(dataBus), .dataOut(tempRegData));

    //Instruction Register instantiation (holds opcode during the second cycle)
    Instruction_Register instructionRegister(.clk(clk), .reset(cpuReset),
                                             .cycle(secondCycle),
                                             .phase(instructionPhase),
                                             .dataBus(dataBus), .operator(operator),
                                             .operand(operand));

    //ALU instantiation
    ALU alu(.opcode(aluOp), .acc(accData), .treg(tempRegData),
            .c_in(flagOutput), .result(aluResult), .c_out(aluCout));

    //Program Stack instantiation
    Program_Stack programStack(.clk(clk), .phase(instructionPhase),
                               .cycle(secondCycle), .reset(cpuReset),
                               .incInhibit(incInhibit), .operation(stackOperations),
                               .dataIn(dataBus), .dataOut(programStackData),
                               .outputEnable(programStackOutputEnable));

    //Flag flip flop instantiation
    Flags flags(.clk(clk), .rst(cpuReset), .c_we(flagWrite),
                .c_in(flagInput), .c(flagOutput));

    // =====================================================================
    // Register file address logic and instantiation
    // =====================================================================

    // For a register pair, the operand supplies the upper 3 bits (pair number)
    // and the phase supplies the lowest bit:
    //   X2/M1/A2 -> LSB 0 (even register)     X3/M2/A1 -> LSB 1 (odd register)
    wire pairLsb = phA1 | phM2 | phX3;

    // FIN sends pair 0 (R0R1) as the ROM address during A1 and A2.
    wire finAddr = fin & (phA1 | phA2);

    // Register address priority:
    //   1. FIN address phases: R0 or R1
    //   2. Pair instructions: {pair number from operand, LSB from phase}
    //   3. Everything else (INC, ADD, SUB, LD, XCH, ISZ): operand is the register number
    assign regSelect = finAddr ? {3'b000, pairLsb} :
                       regPair ? {operand[3:1], pairLsb} :
                                 operand;

    Register_File registerFile(.clk(clk), .reset(cpuReset),
                               .writeEnable(regFileWriteEnable),
                               .outputEnable(regFileOutputEnable),
                               .select(regSelect),
                               .dataIn(dataBus),
                               .dataOut(regFileData));

    // =====================================================================
    // Instruction decoder (raw outputs are NOT phase-qualified)
    // =====================================================================
    wire dec_twoCycle;
    wire dec_aluOutputEnable;
    wire dec_accWriteEnable, dec_accOutputEnable;
    wire dec_tempRegWriteEnable, dec_tempRegOutputEnable;
    wire dec_regFileWriteEnable, dec_regFileOutputEnable;
    wire dec_flagWrite;
    wire dec_operandOutputEnable;
    wire dec_jcn, dec_isz, dec_romDataInhibit;
    wire dec_src, dec_dcl, dec_ioOp, dec_wpm;

    Instruction_Decoder instructionDecoder(
        .operator(operator),
        .operand(operand),
        .cycle(secondCycle),                 // 0 = first machine cycle, 1 = second
        .twoCycle(dec_twoCycle),

        .alu_op(aluOp),                      // straight to the ALU
        .aluOutputEnable(dec_aluOutputEnable),

        .accWriteEnable(dec_accWriteEnable),
        .accOutputEnable(dec_accOutputEnable),

        .tempRegWriteEnable(dec_tempRegWriteEnable),
        .tempRegOutputEnable(dec_tempRegOutputEnable),

        .regFileWriteEnable(dec_regFileWriteEnable),
        .regFileOutputEnable(dec_regFileOutputEnable),
        .regPair(regPair),
        .fin(fin),

        .stackOperations(dec_stackOperations),
        .stackIncInhibit(incInhibit),
        .jcn(dec_jcn),
        .isz(dec_isz),
        .romDataInhibit(dec_romDataInhibit),

        .flagWrite(dec_flagWrite),

        .operandOutputEnable(dec_operandOutputEnable),
        .src(dec_src),
        .dcl(dec_dcl),
        .ioOp(dec_ioOp),
        .wpm(dec_wpm)
    );

    // =====================================================================
    // Cycle tracker: drives secondCycle
    // =====================================================================
    // At the end of X3: if the instruction takes two cycles and we were in
    // the first, the next cycle is the second. Otherwise it is a first cycle.
    reg secondCycleReg;
    always @(posedge clk) begin
        if (cpuReset)
            secondCycleReg <= 1'b0;
        else if (phX3)
            secondCycleReg <= dec_twoCycle & ~secondCycleReg;
    end
    assign secondCycle = secondCycleReg;

    // =====================================================================
    // Conditional jumps: only let the stack jump when the condition is true
    // =====================================================================
    wire isJCN = (operator == 4'h1);
    wire isISZ = (operator == 4'h7);

    // JCN operand: [3]=invert  [2]=ACC==0  [1]=carry==1  [0]=test pin==0 (active low)
    wire jcnCond  = (operand[2] & (accData == 4'h0)) |
                    (operand[1] & flagOutput) |
                    (operand[0] & ~testPin);
    wire jcnTaken = operand[3] ? ~jcnCond : jcnCond;

    // ISZ: temp still holds the OLD Rn in cycle 2, so Rn+1 != 0 means old Rn != 15
    wire iszTaken = (tempRegData != 4'hF);

    assign stackOperations = (isJCN & ~jcnTaken) ? STK_NONE :
                             (isISZ & ~iszTaken) ? STK_NONE :
                                                   dec_stackOperations;

    // =====================================================================
    // Phase gating: AND each raw decoder enable with the right phase
    // =====================================================================
    wire isFIMSRC  = (operator == 4'h2);
    wire isFINJIN  = (operator == 4'h3);
    wire isLD      = (operator == 4'hA);
    wire isXCH     = (operator == 4'hB);
    wire isMemGrp  = (operator == 4'hE);     // RAM/ROM-port group
    // SBM (8) and ADM (B): RAM data -> temp, then ALU -> ACC
    wire isMemArith = isMemGrp & ((operand == 4'h8) | (operand == 4'hB));
    // Reads from RAM/ROM port (SBM RDM RDR ADM RD0-RD3): operand >= 8
    wire memRead = isMemGrp & operand[3];
    // INC, ISZ, ADD, SUB, XCH: Rn is read into temp during X1
    wire regToTemp = (operator == 4'h6) | (operator == 4'h7) | (operator == 4'h8) |
                     (operator == 4'h9) | (operator == 4'hB);

    // ----- Register file read (-> bus) -----
    //  X1    : INC ISZ ADD SUB XCH   (Rn -> temp)
    //  X2    : LD                    (Rn -> ACC)
    //  X2,X3 : SRC                   (even then odd register of the pair)
    //  FIN cycle 2: A1,A2 (ROM address); JIN cycle 2: M1,M2
    wire rfRead = (regToTemp & phX1) |
                  (isLD & phX2) |
                  (isFIMSRC & (phX2 | phX3)) |
                  (isFINJIN & (fin ? (phA1 | phA2) : (phM1 | phM2)));
    assign regFileOutputEnable = dec_regFileOutputEnable & rfRead;

    // ----- Register file write (bus -> register) -----
    //  X2    : INC ISZ (ALU result), XCH (ACC)
    //  M1,M2 : FIM, FIN (ROM byte, even then odd register)
    wire rfWrite = (((operator == 4'h6) | (operator == 4'h7) | isXCH) & phX2) |
                   ((isFIMSRC | isFINJIN) & (phM1 | phM2));
    assign regFileWriteEnable = dec_regFileWriteEnable & rfWrite;

    // ----- Temp register -----
    assign tempRegWriteEnable  = dec_tempRegWriteEnable & (regToTemp ? phX1 : phX2);
    assign tempRegOutputEnable = dec_tempRegOutputEnable & phX3;   // XCH: temp -> ACC

    // ----- ALU result, flags -----
    //  X2 normally; X3 for SBM/ADM (temp was loaded in X2)
    wire aluPhase = isMemArith ? phX3 : phX2;
    assign aluOutputEnable = dec_aluOutputEnable & aluPhase;
    assign flagWrite       = dec_flagWrite & aluPhase;
    assign flagInput       = aluCout;       // carry out of the ALU -> carry flag

    // ----- Accumulator -----
    //  write: X3 for XCH and SBM/ADM, X2 for everything else
    assign accWriteEnable  = dec_accWriteEnable & ((isXCH | isMemArith) ? phX3 : phX2);
    assign accOutputEnable = dec_accOutputEnable & phX2;

    // ----- Operand -> bus (LDM, BBL) -----
    assign operandOutputEnable = dec_operandOutputEnable & phX2;

    // ----- External data (ROM/RAM -> CPU) -----
    //  M1,M2 : instruction/data bytes from ROM (except JIN cycle 2: regfile drives)
    //  X2    : RAM/ROM-port reads (RDM RDR RD0-3, SBM, ADM)
    assign externalDataBufferInEnable = ((phM1 | phM2) & ~dec_romDataInhibit) |
                                        (memRead & phX2);
    assign externalDataBuffer = extDataIn;

    // ----- Strobes and command to ROM/RAM (output ports) -----
    assign srcStrobe = dec_src & (phX2 | phX3);
    assign dclStrobe = dec_dcl & phX2;
    assign ioStrobe  = dec_ioOp & (phX1 | phX2 | phX3);
    assign ioCmd     = operand;

    // ----- Carry is not put on the bus -----
    assign flagOutputEnable = 1'b0;

    // =====================================================================
    // Internal data bus
    // Each source is ANDed with its output enable, then all are ORed.
    // Only one enable should be 1 in any given phase.
    // =====================================================================

    // The stack is masked during FIN's A1/A2 because the register file drives then.
    wire stackBusEnable = programStackOutputEnable & ~finAddr;

    // Everything the CPU drives itself (no external data in here, so no loop)
    wire [3:0] cpuDrivenBus = ({4{accOutputEnable}} & accData) |
                              ({4{tempRegOutputEnable}} & tempRegData) |
                              ({4{aluOutputEnable}} & aluResult) |
                              ({4{stackBusEnable}} & programStackData) |
                              ({4{flagOutputEnable}} & {3'b000, flagOutput}) |
                              ({4{operandOutputEnable}} & operand) |
                              regFileData;    // Register_File gates its own output

    // The full internal bus also sees ROM/RAM data coming in
    assign dataBus = cpuDrivenBus |
                     ({4{externalDataBufferInEnable}} & externalDataBuffer);

    // =====================================================================
    // Outputs to the external bus
    // =====================================================================
    // The CPU drives the external bus in the A and X phases (PC address,
    // SRC address, ACC data). It stays off at M1/M2 (ROM drives) and at X2 of
    // RAM reads (RAM drives). Only cpuDrivenBus goes out, so there is no
    // combinational loop through the shared bus in Topsheet.
    assign extDataOut       = cpuDrivenBus;
    assign extDataOutEnable = ~(phM1 | phM2) & ~(memRead & phX2);

    assign cmRom = ((phase == 3'd4) & dec_ioOp) | ((phase == 3'd6) & dec_src);   // M2 & ioOp, X2 & src
endmodule