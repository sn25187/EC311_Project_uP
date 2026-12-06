`timescale 1ns / 1ps

module Topsheet(
    input clk,
    input reset,
    input UART_TXD_IN,
    
    output [15:0] LED
    );

    // External data bus shared by the CPU, ROM and RAM
    wire [3:0] extdataBus;

    // ---------------- UART receiver ----------------
    wire        UART_valid;
    wire        UART_done;
    wire [7:0]  UART_data;

    UART_Rx uart_rx(.clk(clk), .rst(reset),
                    .rx(UART_TXD_IN),
                    .valid(UART_valid),
                    .data_out(UART_data),
                    .done(UART_done));

    // ---------------- Loader ----------------
    wire [2:0] loader_state;
    wire [3:0] loader_out;
    wire       write_en;        // 1 while the loader owns the ROM
    wire       rst_ROM;

    Loader loader(.clk(clk), .rst(reset),
                  .valid(UART_valid),
                  .data_in(UART_data),
                  .in_done(UART_done),
                  .write_en(write_en),
                  .phase(loader_state),
                  .data_out(loader_out),
                  .rst_ROM(rst_ROM));

    // ---------------- Microprocessor ----------------
    wire [2:0] processor_state;
    wire       processor_sync;
    wire [3:0] processor_data;          // CPU -> bus
    wire       ProcessorOutputEnable;
    wire       cmRom;
    wire       srcStrobe, dclStrobe, ioStrobe;
    wire [3:0] ioCmd;                   // must be 4 bits wide

    Microprocessor microprocessor(
        .clk(clk),
        .cpuReset(reset | write_en),    // held in reset while the loader writes
        .testPin(1'b1),
        .cmROM(cmRom),                 // active low, so 1 = not asserted
        .extDataIn(extdataBus),
        .extDataOut(processor_data),
        .extDataOutEnable(ProcessorOutputEnable),
        .phase(processor_state),
        .sync(processor_sync),
        .srcStrobe(srcStrobe),
        .dclStrobe(dclStrobe),
        .ioStrobe(ioStrobe),
        .ioCmd(ioCmd)
    );

    // ---------------- ROM ----------------
    wire [3:0] RomData;
    wire RomOutputEnable;
    wire [2:0] ROM_phase = write_en? loader_state : processor_state;  // 3 bits
    wire [31:0] romIoOut;

    ROM rom(.clk(clk), .reset(reset),
            .phase(ROM_phase),
            .CM_ROM(cmRom & ~write_en),
            .dataIn(write_en? loader_out : extdataBus),
            .writeEnable(write_en),
            .outputEnable(RomOutputEnable),
            .dataOut(RomData),
            .ioIn(32'b0),            // or {16'b0, SW} to use the switches as input ports
            .ioOut(romIoOut));

    assign LED = {write_en, 3'b000, romIoOut[11:0]};  // LED15 = "loader active"
    // ---------------- RAM ----------------
    wire [3:0] RamData;
    wire       RamOutputEnable;

    RAM #(.NUM_BANKS(4)) ram(
        .clk(clk),
        .reset(reset),
        .phase(processor_state),
        .srcStrobe(srcStrobe),
        .dclStrobe(dclStrobe),
        .ioStrobe(ioStrobe),
        .ioCmd(ioCmd),
        .dataIn(extdataBus),
        .dataOut(RamData),
        .outputEnable(RamOutputEnable),
        .portOut()                      // output-port pins not used
    );

    // ---------------- Shared external bus ----------------
    // Whoever is enabled drives the bus; everyone else contributes 0.
    assign extdataBus = ({4{RomOutputEnable}}       & RomData) |
                        ({4{RamOutputEnable}}       & RamData) |
                        ({4{ProcessorOutputEnable}} & processor_data);

endmodule