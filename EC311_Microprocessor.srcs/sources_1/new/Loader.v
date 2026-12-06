//calude says data_in wouldn't be latched. lowkey disagree. double check in tb

`timescale 1ns / 1ps

module Loader (
    input wire clk,
    input wire rst,
    input wire valid,
    input wire [7:0] data_in,
    input wire in_done,

    output reg write_en, // to ROM --> 1 means write to memory. --> only turn to 0 when writing is done

    output reg [2:0] phase,
    output reg [3:0] data_out,
    output reg rst_ROM // turn this on before i start writing to the ROM

    //rst_CPU_tgen = !write_en
    //out_done = !write_en
);

    reg [11:0] prgmcntr = 0; // ROM has 4096 addresses, which can be stored in 12 bits

    //timimg generator stuff
    wire[2:0] tstate;
    Timing_Generator tgen (
                            .clk(clk), 
                            .rst(rst), 
                            .state(tstate), 
                            .sync());
    localparam A1 = 0, A2 = 1, A3 = 2, M1 = 3, M2 = 4, X1 = 5, X2 = 6, X3 = 7;

    // to help load at the right times
    wire valid_posedge;
    PosedgeDetector valid_posedge_detector(clk, rst, valid, valid_posedge);

    //states of this module stuff
    localparam RESET_ROM = 0,
               WAIT_FOR_FRAME = 1,
               WAIT_FOR_A1 = 2,
               LOADING = 3,
               DONE = 4;
    reg[2:0] lstate = RESET_ROM;

    // hold time for ROM reset
    reg [3:0] rom_rst_hold_time = 0;


    always @(posedge clk) begin
        write_en <= 1;
        if (rst) begin
            rom_rst_hold_time <= 0;
            rst_ROM  <= 0;
            prgmcntr <= 0;
            data_out <= 0;
            phase    <= X1;
            lstate   <= RESET_ROM;
        end else begin
            phase <= (lstate == LOADING) ? tstate : X1;   // only expose A1..M2 during a load
            case (lstate)
                RESET_ROM: begin
                    if (rom_rst_hold_time != 4'b1111) begin
                        rom_rst_hold_time <= rom_rst_hold_time + 1;
                        rst_ROM <= 1;
                    end else begin
                        rst_ROM <= 0;
                        lstate  <= WAIT_FOR_FRAME;
                    end
                end
                WAIT_FOR_FRAME: begin
                    if (valid_posedge)  lstate <= WAIT_FOR_A1;   // valid first: done can arrive with the last byte
                    else if (in_done)   lstate <= DONE;          // was "=", now non-blocking
                end
                WAIT_FOR_A1: lstate <= (tstate == X3) ? LOADING : WAIT_FOR_A1;
                LOADING: begin
                    case (tstate)
                        A1: data_out <= prgmcntr[3:0];
                        A2: data_out <= prgmcntr[7:4];
                        A3: data_out <= prgmcntr[11:8];
                        M1: data_out <= data_in[7:4];
                        M2: begin
                            data_out <= data_in[3:0];
                            prgmcntr <= prgmcntr + 1;
                            lstate   <= WAIT_FOR_FRAME;
                        end
                    endcase
                end
                DONE: write_en <= 0;
            endcase
        end
    end
endmodule


// address is expected as low mid high
// data is expected  high low 