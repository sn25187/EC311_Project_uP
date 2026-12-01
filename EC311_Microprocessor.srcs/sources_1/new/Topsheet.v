`timescale 1ns / 1ps

module Topsheet(
    input clk,
    input reset,
    input UART_TXD_IN
    );

    // External data bus shared by the CPU, ROM (and later RAM)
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
    wire       srcStrobe, dclStrobe, ioStrobe;
    wire [3:0] ioCmd;

    Microprocessor microprocessor(
        .clk(clk),
        .cpuReset(reset | write_en),    // held in reset while the loader writes
        .testPin(1'b1),                 // active low, so 1 = not asserted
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
    wire       RomOutputEnable;
    wire [2:0] ROM_phase = write_en ? loader_state : processor_state;  // 3 bits

    ROM rom(.clk(clk),
            .reset(reset),
            .phase(ROM_phase),
            .dataIn(write_en ? loader_out : processor_data),  // loader data, or the CPU's PC address
            .writeEnable(write_en),
            .outputEnable(RomOutputEnable),
            .dataOut(RomData));

    // ---------------- Shared external bus ----------------
    // Whoever is enabled drives the bus; everyone else contributes 0.
    // Later, add the RAM here: | ({4{RamOutputEnable}} & RamData)
    assign extdataBus = ({4{RomOutputEnable}}       & RomData) |
                        ({4{ProcessorOutputEnable}} & processor_data);

endmodule