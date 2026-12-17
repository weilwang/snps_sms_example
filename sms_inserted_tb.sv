// Copyright (C) 2026 Weili Wang / Rubylili Inc. All Rights Reserved.
//
// CSV-driven testbench for sms_inserted_top.
// TRST is active-low and named "trst".
// Do NOT use tdo_oe when checking TDO.
// Function clock (at-speed) and TCK periods are configurable via $value$plusargs.

`timescale 1ns/1ps

import uvm_pkg::*;
`include "uvm_macros.svh"

module sms_inserted_tb;

    // -------------------------------------------------------------------------
    // Plusargs
    // -------------------------------------------------------------------------
    real func_period = 1.0;     // default 1 ns (at-speed)
    real tck_period  = 100.0;   // default 100 ns
    real fraction    = 0.1;     // fraction of TCK for setup
    string csv_file  = "test_sequence.csv";

    initial begin
        if (!$value$plusargs("func_period=%f", func_period))
            func_period = 1.0;
        if (!$value$plusargs("tck_period=%f", tck_period))
            tck_period = 100.0;
        if (!$value$plusargs("fraction=%f", fraction))
            fraction = 0.1;
        if (!$value$plusargs("csv=%s", csv_file))
            csv_file = "test_sequence.csv";

        $display("TB: func_period=%.3f ns, tck_period=%.1f ns, fraction=%.3f, csv=%s",
                 func_period, tck_period, fraction, csv_file);
    end

    // -------------------------------------------------------------------------
    // Signals – defaults: trst=0, tms=1, tdi=0, tck=0
    // -------------------------------------------------------------------------
    reg  tck  = 1'b0;
    reg  trst = 1'b0;           // active low, default 0 (reset asserted)
    reg  tms  = 1'b1;
    reg  tdi  = 1'b0;
    wire tdo;
    wire tdo_oe;                // present but MUST NOT be used for checking

    reg  func_clk = 1'b0;       // at-speed functional / MBIST clock

    // -------------------------------------------------------------------------
    // DUT
    // -------------------------------------------------------------------------
    sms_inserted_top dut (
        .tck     (tck),
        .trst    (trst),
        .tms     (tms),
        .tdi     (tdi),
        .tdo     (tdo),
        .tdo_oe  (tdo_oe),
        .func_clk(func_clk)
    );

    // -------------------------------------------------------------------------
    // VCD dump
    // -------------------------------------------------------------------------
    initial begin
        $dumpfile("sms_inserted_tb.vcd");
        $dumpvars(0, sms_inserted_tb);
    end

    // -------------------------------------------------------------------------
    // Clock generation
    // -------------------------------------------------------------------------
    // At-speed function clock
    always #(func_period/2.0) func_clk = ~func_clk;

    // TCK
    always #(tck_period/2.0) tck = ~tck;

    // -------------------------------------------------------------------------
    // CSV sequence player
    // -------------------------------------------------------------------------
    integer fd;
    integer step, trst_val, tms_val, tdi_val, tdo_val, mask_val, repeat_cyc;
    integer line_num = 0;
    string  line;

    initial begin
        #1; // allow plusargs to settle

        fd = $fopen(csv_file, "r");
        if (fd == 0) begin
            `uvm_error("TB", $sformatf("Cannot open CSV file %s", csv_file))
            $finish;
        end

        // Skip first row (header)
        void'($fgets(line, fd));
        line_num = 1;

        forever begin
            // Wait for negedge TCK
            @(negedge tck);

            // Read next CSV line
            if ($fscanf(fd, "%d,%d,%d,%d,%d,%d,%d\n",
                        step, trst_val, tms_val, tdi_val, tdo_val, mask_val, repeat_cyc) != 7) begin
                $display("TB: End of CSV or parse error at line %0d", line_num);
                break;
            end
            line_num++;

            // After a fraction of TCK, apply TRST and TMS
            #(tck_period * fraction);
            trst = trst_val[0];
            tms  = tms_val[0];

            // If MASK is high, compare TDO (do NOT look at tdo_oe)
            if (mask_val) begin
                if (tdo !== tdo_val[0]) begin
                    `uvm_error("TB", $sformatf("TDO mismatch at step %0d: expected %0b, got %0b",
                                               step, tdo_val[0], tdo))
                end
            end

            // On the next posedge TCK, after a fraction of TCK, apply TDI
            @(posedge tck);
            #(tck_period * fraction);
            tdi = tdi_val[0];

            // Repeat for (Repeat_cyc - 1) additional TCK cycles
            repeat (repeat_cyc > 1 ? repeat_cyc - 1 : 0) begin
                @(negedge tck);
                #(tck_period * fraction);
                trst = trst_val[0];
                tms  = tms_val[0];

                if (mask_val) begin
                    if (tdo !== tdo_val[0]) begin
                        `uvm_error("TB", $sformatf("TDO mismatch at step %0d (repeat): expected %0b, got %0b",
                                                   step, tdo_val[0], tdo))
                    end
                end

                @(posedge tck);
                #(tck_period * fraction);
                tdi = tdi_val[0];
            end
        end

        $fclose(fd);
        #100;
        $display("TB: Sequence finished");
        $finish;
    end

endmodule
