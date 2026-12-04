`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/01/2026 11:52:38 AM
// Design Name: 
// Module Name: ROM_Chip_tb
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////
module ROM_Chip_tb;

    localparam PH_A1 = 0, PH_A2 = 1, PH_A3 = 2, PH_M1 = 3,
               PH_M2 = 4, PH_X1 = 5, PH_X2 = 6, PH_X3 = 7;

    // ------------------------------------------------------------
    // Clock / stimulus
    // ------------------------------------------------------------
    reg clk = 0;
    always #5 clk = ~clk;

    reg        reset;
    reg        CM_ROM;
    reg        writeEnable;
    reg  [2:0] phase;
    reg  [3:0] dataIn;
    reg  [3:0] ioIn0, ioIn1;

    wire [3:0] dataOut0, dataOut1;
    wire       dataOE0,  dataOE1;
    wire [3:0] ioOut0,   ioOut1;

    // ------------------------------------------------------------
    // DUTs
    // ------------------------------------------------------------
    ROM_Chip #(.identity(4'h1), .IO_DIR(4'b0011)) dut0 (
        .clk(clk), .reset(reset), .CM_ROM(CM_ROM), .writeEnable(writeEnable),
        .phase(phase), .dataIn(dataIn), .dataOut(dataOut0), .dataOE(dataOE0),
        .ioIn(ioIn0), .ioOut(ioOut0));

    ROM_Chip #(.identity(4'h2), .IO_DIR(4'b1111)) dut1 (
        .clk(clk), .reset(reset), .CM_ROM(CM_ROM), .writeEnable(writeEnable),
        .phase(phase), .dataIn(dataIn), .dataOut(dataOut1), .dataOE(dataOE1),
        .ioIn(ioIn1), .ioOut(ioOut1));

    // ------------------------------------------------------------
    // Bookkeeping
    // ------------------------------------------------------------
    integer errors = 0;
    integer checks = 0;
    reg we_r = 0;

    // Outputs sampled just before the rising edge of each phase
    reg [3:0] m1_out0, m2_out0, x2_out0, m1_out1, m2_out1, x2_out1;
    reg       m1_oe0,  m2_oe0,  x2_oe0,  m1_oe1,  m2_oe1,  x2_oe1;

    task check4(input [8*40-1:0] name, input [3:0] got, input [3:0] exp);
    begin
        checks = checks + 1;
        if (got !== exp) begin
            errors = errors + 1;
            $display("[FAIL] t=%0t  %0s: got %h, expected %h", $time, name, got, exp);
        end
    end
    endtask

    task check1(input [8*40-1:0] name, input got, input exp);
    begin
        checks = checks + 1;
        if (got !== exp) begin
            errors = errors + 1;
            $display("[FAIL] t=%0t  %0s: got %b, expected %b", $time, name, got, exp);
        end
    end
    endtask

    // ------------------------------------------------------------
    // One clock = one phase. Inputs change on negedge, outputs are
    // sampled 1ns later (combinational outputs settled, before posedge).
    // ------------------------------------------------------------
    task step(input [2:0] ph, input [3:0] d, input cm);
    begin
        @(negedge clk);
        phase       = ph;
        dataIn      = d;
        CM_ROM      = cm;
        writeEnable = we_r;
        #1;
        case (ph)
            PH_M1: begin
                m1_out0 = dataOut0; m1_oe0 = dataOE0;
                m1_out1 = dataOut1; m1_oe1 = dataOE1;
            end
            PH_M2: begin
                m2_out0 = dataOut0; m2_oe0 = dataOE0;
                m2_out1 = dataOut1; m2_oe1 = dataOE1;
            end
            PH_X2: begin
                x2_out0 = dataOut0; x2_oe0 = dataOE0;
                x2_out1 = dataOut1; x2_oe1 = dataOE1;
            end
            default: begin
                // Nobody may drive the bus outside M1/M2/X2
                checks = checks + 1;
                if (dataOE0 || dataOE1) begin
                    errors = errors + 1;
                    $display("[FAIL] t=%0t  stray dataOE in phase %0d (oe0=%b oe1=%b)",
                             $time, ph, dataOE0, dataOE1);
                end
            end
        endcase
    end
    endtask

    // One full 8-phase instruction cycle
    task cycle(input [7:0] addr, input [3:0] a3,
               input [3:0] m1,   input [3:0] m2, input cm_m2,
               input [3:0] x2,   input cm_x2,    input we);
    begin
        we_r = we;
        step(PH_A1, addr[3:0], 1'b0);
        step(PH_A2, addr[7:4], 1'b0);
        step(PH_A3, a3,        1'b0);
        step(PH_M1, m1,        1'b0);
        step(PH_M2, m2,        cm_m2);
        step(PH_X1, 4'h0,      1'b0);
        step(PH_X2, x2,        cm_x2);
        step(PH_X3, 4'h0,      1'b0);
    end
    endtask

    // ------------------------------------------------------------
    // Higher-level helpers
    // ------------------------------------------------------------

    // Loader write: writeEnable high, byte presented on M1 (hi) / M2 (lo)
    task load_byte(input [3:0] chip, input [7:0] addr, input [7:0] val);
    begin
        cycle(addr, chip, val[7:4], val[3:0], 1'b0, 4'h0, 1'b0, 1'b1);
        // ROM must not drive the bus while loading
        check1("load: dut0 M1 OE", m1_oe0, 1'b0);
        check1("load: dut0 M2 OE", m2_oe0, 1'b0);
        check1("load: dut1 M1 OE", m1_oe1, 1'b0);
        check1("load: dut1 M2 OE", m2_oe1, 1'b0);
    end
    endtask

    // Normal ROM read: check M1 (hi nibble) and M2 (lo nibble)
    task expect_rom(input [3:0] chip, input [7:0] addr, input [7:0] exp);
    begin
        cycle(addr, chip, 4'h0, 4'h0, 1'b0, 4'h0, 1'b0, 1'b0);
        if (chip == 4'h1) begin
            check1("rom0 M1 OE",  m1_oe0, 1'b1);
            check1("rom0 M2 OE",  m2_oe0, 1'b1);
            check4("rom0 hi",     m1_out0, exp[7:4]);
            check4("rom0 lo",     m2_out0, exp[3:0]);
            check1("rom1 M1 OE (not selected)", m1_oe1, 1'b0);
            check1("rom1 M2 OE (not selected)", m2_oe1, 1'b0);
        end else if (chip == 4'h2) begin
            check1("rom1 M1 OE",  m1_oe1, 1'b1);
            check1("rom1 M2 OE",  m2_oe1, 1'b1);
            check4("rom1 hi",     m1_out1, exp[7:4]);
            check4("rom1 lo",     m2_out1, exp[3:0]);
            check1("rom0 M1 OE (not selected)", m1_oe0, 1'b0);
            check1("rom0 M2 OE (not selected)", m2_oe0, 1'b0);
        end else begin
            check1("no chip: oe0 M1", m1_oe0, 1'b0);
            check1("no chip: oe0 M2", m2_oe0, 1'b0);
            check1("no chip: oe1 M1", m1_oe1, 1'b0);
            check1("no chip: oe1 M2", m2_oe1, 1'b0);
        end
    end
    endtask

    // SRC: CM_ROM high during X2, chip number on the bus at X2.
    // A3 = F so neither ROM answers the instruction fetch.
    task do_src(input [3:0] chip);
    begin
        cycle(8'h00, 4'hF, 4'h2, 4'h1, 1'b0, chip, 1'b1, 1'b0);
    end
    endtask

    // I/O instruction (OPR/OPA): CM_ROM high during M2, low at X2
    task do_io(input [3:0] opr, input [3:0] opa, input [3:0] x2data, input cm_m2);
    begin
        cycle(8'h00, 4'hF, opr, opa, cm_m2, x2data, 1'b0, 1'b0);
    end
    endtask

    task do_reset;
    begin
        @(negedge clk); reset = 1;
        @(negedge clk);
        @(negedge clk); reset = 0;
    end
    endtask

    // ------------------------------------------------------------
    // Watchdog + waveform
    // ------------------------------------------------------------
    initial begin
        #200000;
        $display("[FAIL] watchdog timeout");
        $finish;
    end

    initial begin
        $dumpfile("ROM_Chip_tb.vcd");
        $dumpvars(0, ROM_Chip_tb);
    end

    // ------------------------------------------------------------
    // Test sequence
    // ------------------------------------------------------------
    initial begin
        reset = 1; CM_ROM = 0; writeEnable = 0; phase = PH_X3; dataIn = 0;
        ioIn0 = 4'h0; ioIn1 = 4'h0;
        {m1_out0, m2_out0, x2_out0, m1_out1, m2_out1, x2_out1} = 0;
        {m1_oe0, m2_oe0, x2_oe0, m1_oe1, m2_oe1, x2_oe1} = 0;

        do_reset;

        // ---- T1: reset state ----
        $display("T1: reset state");
        check4("ioOut0 after reset", ioOut0, 4'h0);
        check4("ioOut1 after reset", ioOut1, 4'h0);
        check1("dataOE0 after reset", dataOE0, 1'b0);
        check1("dataOE1 after reset", dataOE1, 1'b0);

        // ---- T2: unwritten memory reads as 00 ----
        $display("T2: unwritten memory");
        expect_rom(4'h1, 8'h00, 8'h00);
        expect_rom(4'h2, 8'h80, 8'h00);

        // ---- T3: loader writes + readback ----
        $display("T3: loader write / readback");
        load_byte(4'h1, 8'h00, 8'hA5);
        load_byte(4'h1, 8'h01, 8'h3C);
        load_byte(4'h1, 8'h5A, 8'h7E);
        load_byte(4'h1, 8'hFF, 8'h81);
        load_byte(4'h2, 8'h00, 8'h96);
        load_byte(4'h2, 8'hFF, 8'h18);

        expect_rom(4'h1, 8'h00, 8'hA5);
        expect_rom(4'h1, 8'h01, 8'h3C);
        expect_rom(4'h1, 8'h5A, 8'h7E);
        expect_rom(4'h1, 8'hFF, 8'h81);
        expect_rom(4'h2, 8'h00, 8'h96);   // same address, different chip
        expect_rom(4'h2, 8'hFF, 8'h18);
        expect_rom(4'h2, 8'h01, 8'h00);   // chip 1 write didn't leak into chip 2
        expect_rom(4'h1, 8'h02, 8'h00);   // neighbouring address untouched

        // ---- T4: loading to a non-existent chip changes nothing ----
        $display("T4: load to unselected chip");
        load_byte(4'h3, 8'h10, 8'hFF);
        expect_rom(4'h1, 8'h10, 8'h00);
        expect_rom(4'h2, 8'h10, 8'h00);
        expect_rom(4'h3, 8'h10, 8'h00);   // no chip should drive

        // ---- T5: overwrite ----
        $display("T5: overwrite");
        load_byte(4'h1, 8'h00, 8'h5A);
        expect_rom(4'h1, 8'h00, 8'h5A);
        expect_rom(4'h2, 8'h00, 8'h96);

        // ---- T6: WRR ----
        $display("T6: WRR");
        do_src(4'h1);
        do_io(4'hE, 4'h2, 4'hA, 1'b1);               // WRR 0xA
        check4("WRR A -> ioOut0 (masked by ~IO_DIR)", ioOut0, 4'h8);
        check4("WRR A -> ioOut1 untouched",            ioOut1, 4'h0);

        // output latch persists through unrelated cycles
        expect_rom(4'h1, 8'h01, 8'h3C);
        check4("ioOut0 persists", ioOut0, 4'h8);

        // ---- T7: things that must NOT write the port ----
        $display("T7: WRR gating");
        do_src(4'h1);
        do_io(4'hE, 4'h2, 4'h5, 1'b0);               // CM_ROM low at M2
        check4("no CM_ROM at M2 -> no write", ioOut0, 4'h8);
        do_io(4'hE, 4'h3, 4'h5, 1'b1);               // wrong OPA
        check4("wrong OPA -> no write", ioOut0, 4'h8);
        do_io(4'hD, 4'h2, 4'h5, 1'b1);               // wrong OPR
        check4("wrong OPR -> no write", ioOut0, 4'h8);

        // ---- T8: SRC to the other chip deselects chip 1 ----
        $display("T8: chip select via SRC");
        do_src(4'h2);
        do_io(4'hE, 4'h2, 4'hF, 1'b1);
        check4("dut0 not selected -> unchanged", ioOut0, 4'h8);
        check4("dut1 all-input -> ioOut1 = 0",   ioOut1, 4'h0);

        // ---- T9: WRR value masking ----
        $display("T9: WRR masking");
        do_src(4'h1);
        do_io(4'hE, 4'h2, 4'hF, 1'b1);
        check4("WRR F -> only output pins", ioOut0, 4'hC);
        do_io(4'hE, 4'h2, 4'h4, 1'b1);               // selection persists
        check4("WRR 4", ioOut0, 4'h4);
        do_io(4'hE, 4'h2, 4'h0, 1'b1);
        check4("WRR 0", ioOut0, 4'h0);

        // ---- T10: RDR ----
        $display("T10: RDR");
        ioIn0 = 4'b1010; ioIn1 = 4'b0110;
        do_src(4'h1);
        do_io(4'hE, 4'hA, 4'h0, 1'b1);
        check1("RDR dut0 OE",            x2_oe0, 1'b1);
        check4("RDR dut0 data (&IO_DIR)", x2_out0, 4'b0010);
        check1("RDR dut1 OE (not sel)",  x2_oe1, 1'b0);
        check1("RDR dut0 no M1 drive",   m1_oe0, 1'b0);
        check1("RDR dut0 no M2 drive",   m2_oe0, 1'b0);

        ioIn0 = 4'hF;
        do_io(4'hE, 4'hA, 4'h0, 1'b1);
        check4("RDR dut0 F -> 3", x2_out0, 4'h3);

        do_src(4'h2);
        do_io(4'hE, 4'hA, 4'h0, 1'b1);
        check1("RDR dut1 OE",           x2_oe1, 1'b1);
        check4("RDR dut1 data (all in)", x2_out1, 4'b0110);
        check1("RDR dut0 OE (deselected)", x2_oe0, 1'b0);

        // RDR without CM_ROM at M2 -> no drive
        do_io(4'hE, 4'hA, 4'h0, 1'b0);
        check1("RDR w/o CM_ROM dut1", x2_oe1, 1'b0);
        check1("RDR w/o CM_ROM dut0", x2_oe0, 1'b0);

        // ---- T11: reset ----
        $display("T11: reset");
        do_src(4'h1);
        do_io(4'hE, 4'h2, 4'hF, 1'b1);
        check4("pre-reset ioOut0", ioOut0, 4'hC);
        do_reset;
        check4("post-reset ioOut0", ioOut0, 4'h0);
        // selectedIO cleared -> RDR without a new SRC must not drive
        ioIn0 = 4'hF;
        do_io(4'hE, 4'hA, 4'h0, 1'b1);
        check1("RDR after reset w/o SRC", x2_oe0, 1'b0);
        // Memory contents are NOT cleared by reset in this design
        expect_rom(4'h1, 8'h5A, 8'h7E);

        // ---- Summary ----
        $display("--------------------------------------------");
        if (errors == 0) $display("PASS: %0d checks, 0 errors", checks);
        else             $display("FAIL: %0d checks, %0d errors", checks, errors);
        $display("--------------------------------------------");
        $finish;
    end

endmodule