`timescale 1ns / 1ps

// lol note from lulu: empty () in modules means idk what to put there yet

module Topsheet(
    input clk,
    input reset,
    input UART_TXD_IN
    );


    
    // TIMING GENERATOR FOR PROCESSOR
    wire [2:0] processor_state;
    wire processor_sync;
    Timing_Generator processor_tgen(clk, rst, processor_state, processor_sync);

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
    ROM rom(.clk(clk), 
            .reset(reset), 
            .lphase(loader_state), .cphase(processor_state), 
            .dataIn(loader_out), 
            .writeEnable(write_en), .outputEnable(),
            .dataOut());

    
endmodule
