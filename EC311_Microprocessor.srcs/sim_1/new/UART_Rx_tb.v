`timescale 1ns / 1ps
//==============================================================================
// Short smoke test for UART_Rx: confirms bytes are received correctly.
// Total sim time is about 16 us (vs ~6.7 ms for the full testbench).
//
// Sends 2 header bytes (not output, stored in higher/lower) followed by
// 8 data bytes (each should produce a 1-clock valid pulse with matching
// data_out).
//==============================================================================
module UART_Rx_tb;

    // 16 clks/bit keeps the sim short. Only the ratio matters to the DUT.
    parameter CLK_FREQ  = 1_600_000;
    parameter BAUD_RATE = 100_000;

    localparam CLK_PER_BIT = CLK_FREQ / BAUD_RATE;
    localparam BIT_TIME    = CLK_PER_BIT * 10;   // 10 ns clock

    reg        clk = 0;
    reg        rst = 1;
    reg        rx  = 1;
    wire       valid;
    wire [7:0] data_out;
    wire       done;

    UART_Rx #(.CLK_FREQ(CLK_FREQ), .BAUD_RATE(BAUD_RATE)) dut (
        .clk(clk), .rst(rst), .rx(rx),
        .valid(valid), .data_out(data_out), .done(done)
    );

    always #5 clk = ~clk;

    // Expected data bytes (the 8 bytes after the two header bytes)
    reg [7:0] expected [0:7];
    integer   rx_count = 0;
    integer   errors   = 0;

    initial begin
        expected[0] = 8'hA5;
        expected[1] = 8'h3C;
        expected[2] = 8'h00;
        expected[3] = 8'hFF;
        expected[4] = 8'h5A;
        expected[5] = 8'h01;
        expected[6] = 8'h80;
        expected[7] = 8'h42;
    end

    // Check every valid pulse against the expected list
    always @(posedge clk) begin
        if (!rst && valid) begin
            if (rx_count < 8 && data_out === expected[rx_count])
                $display("SUCCESS",$time, rx_count,  );
            else begin
                errors = errors + 1;
                $display("FAIL",$time, rx_count, data_out, expected[rx_count]);
            end
            rx_count = rx_count + 1;
        end
    end

    task send_byte(input [7:0] d);
        integer i;
        begin
            rx = 0; #(BIT_TIME);                                   // start
            for (i = 0; i < 8; i = i + 1) begin rx = d[i]; #(BIT_TIME); end // data, LSB first
            rx = 1; #(BIT_TIME);                                   // stop
        end
    endtask

    integer k;
    initial begin
        // reset
        repeat (5) @(posedge clk);
        #1 rst = 0;
        repeat (5) @(posedge clk);

        // two header bytes (consumed internally, no valid pulse)
        send_byte(8'hDE);
        send_byte(8'hAD);

        // eight data bytes
        for (k = 0; k < 8; k = k + 1) send_byte(expected[k]);

        #(2 * BIT_TIME);
        
        //Testing if packet is held//
        //send_byte(8'hA5);
        //#(BIT_TIME);   if (data_out !== 8'hA5) $display("FAIL: lost value after 1 bits");
        //#(2 * BIT_TIME);  if (data_out !== 8'hA5) $display("FAIL: lost value after 2 bits");
        //#(5 * BIT_TIME);   if (data_out !== 8'hA5) $display("FAIL: lost value after 5 bits");
        //#(50 * BIT_TIME);  if (data_out !== 8'hA5) $display("FAIL: lost value after 50 bits");
        
        if (rx_count == 8 && errors == 0)
            $display("PASS");
        else
            $display("FAIL", rx_count, errors);
        $finish;
    end
endmodule
