//kept highre and lower for optimization later. if i don't have time for it, i will remove higher and lower


`timescale 1ns / 1ps

module UART_Rx #(
    parameter CLK_FREQ = 100_000_000, 
    parameter BAUD_RATE = 115200 // change to actual baud rate if necessary
)(
    input wire clk,
    input wire rst,
    input wire rx, //TODO: set the UART Rx to "Rx" in the constraint file
    output reg valid,
    output reg [7:0] data_out,
    output reg done
);

    //TIMING PARAMS
    localparam clk_per_bit = CLK_FREQ/BAUD_RATE; // number of clock ticks that happen while each bit arrives
    localparam half_bit = clk_per_bit/2;         //half the amount of time to elpase for each bit, so i can sample at the middle of each bit, where noise is low
    localparam maxtcount = $clog2(clk_per_bit);  //log_2(clk_per_bit) to find max number of bits needed in tcount

    //possible states
    localparam idle=2'b00;
    localparam start=2'b01;
    localparam data=2'b10;
    localparam stop=2'b11;

    reg [1:0] state = idle;         // initiate the state to idle
    reg [maxtcount:0] tcount = 0;   // counts clk edges elapsed
    reg [2:0] bitind = 0;           // keeps track of the index of the bit i'm on in an UART frame
    reg [7:0] reader = 0;           //adds ff2 to the MSB as bits come in

    // put the input through two flipflops to avoid metastability (lowkey figure out why this works)
    reg ff1=1'b1; //default to 1 cuz idle is 1
    reg ff2=1'b1;

    always@(posedge clk) begin
        ff1 <= rx;
        ff2 <= ff1;
    end

    reg [7:0] higher;
    reg [7:0] lower;
    reg [12:0] byte_count = 0;


    always@(posedge clk) begin
        valid<=0;
        if(rst) begin
            valid <= 0;
            data_out <= 8'b11111111;
            state <= idle;
            tcount <= 0;
            bitind <= 0;
            reader <= 8'b11111111;
            done <= 0;
            byte_count <= 0; //setting this to 0 will reset higher and lower in a case statement below
        end else if(done != 1) begin
            case(state)
                idle: begin
                    tcount <= 0;
                    bitind <= 0;
                    reader <= 8'b11111111;
                    if(ff2  == 0) state <= start;
                end

                start: begin
                    if(tcount == half_bit-1) begin 
                        tcount <= 0;
                        state <= (ff2 == 0)? data:idle; // if the zero wasn't noise, it's time ot start reading data
                    end else tcount <= tcount + 1;
                end

                data: begin
                    if(tcount == clk_per_bit-1) begin 
                        tcount <= 0;
                        reader <= {ff2, reader[7:1]};
                        
                        if(bitind == 7) state <= stop;
                        else bitind <= bitind +1;
                    end else tcount <= tcount + 1;
                end

                stop: begin
                    if(tcount == clk_per_bit-1) begin 
                        state <= idle;
                        tcount <= 0;
                        if(ff2 == 1) begin
                            byte_count <= byte_count +1;
                            if(byte_count == 0) higher <= reader;
                            else if(byte_count == 1) lower <= reader;
                            else if(byte_count >= 4097) begin
                                valid <= 0;
                                done <= 1;
                            end
                            else begin
                                valid <= 1;
                                data_out <= reader;
                            end
                        end 
                    end else tcount <= tcount+1;
                end
            endcase
        end
    end
endmodule