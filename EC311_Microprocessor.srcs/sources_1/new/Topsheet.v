`timescale 1ns / 1ps

// lol note from lulu: empty () in modules means idk what to put there yet

module Topsheet(
    input clk,
    input reset,
    input UART_TXD_IN
    );
    //External data bus for data transmission
    wire [3:0] extdataBus;
    
    //External Buffer lines
    wire externalDataBufferInEnable;
    wire [3:0] externalDataBuffer;
    
    // TIMING GENERATOR FOR PROCESSOR
    wire [2:0] processor_state;
    wire processor_sync;

    //UART_RX
    wire UART_done;
    UART_Rx uart_rx(.clk(clk), .reset(reset), 
                    .rx(UART_TXD_IN), 
                    .valid(),
                    .data_out(),
                    .done()
                    );

    //LOADER
    wire [2:0] loader_state;
    wire [3:0] loader_out;
    wire write_en;
    Loader loader(.clk(clk), .reset(reset), 
                  .valid(), 
                  .data_in(UART_data), 
                  .in_done(UART_done), 
                  .write_en(write_en), 
                  .phase(loader_state), 
                  .data_out(loader_out), 
                  .rst_ROM()
                  );
    
    //ROM
    wire [3:0]RomData;
    wire RomOutputEnable;
    wire ROM_phase = (write_en)? loader_state : processor_state;
    ROM rom(.clk(clk), 
            .reset(reset), 
            .phase(ROM_phase), 
            .dataIn(loader_out), 
            .writeEnable(write_en), .outputEnable(),
            .dataOut(RomData));
    
    //Microprocessor
    wire [3:0] processor_data;
    wire ProcessorOutputEnable;
    wire srcStrobe, dclStrobe, ioStrobe, ioCmd;
    Microprocessor microprocessor(
            .clk(clk),
            .cpuReset(write_en),
            .testPin(),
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
    
    
    
    assign extdataBus = {{4{RomOutputEnable}} & RomData} |
                        {{4{ProcessorOutputEnable}} & processor_data} ;
endmodule
