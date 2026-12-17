// Copyright (C) 2026 Weili Wang / Rubylili Inc. All Rights Reserved.
//
// Educational SMS-style hierarchy example (1-port + 2-port SRAMs + TAP).
// TRST is active-low and named "trst" (not trst_n).
// At-speed function clock is used for MBIST when test mode is asserted.

`timescale 1ns/1ps

//==============================================================================
// 1-Port SRAM
//==============================================================================
module sram_1p #(
    parameter ADDR_WIDTH = 6,
    parameter DATA_WIDTH = 16
)(
    input  wire                     clk,
    input  wire                     ce,
    input  wire                     we,
    input  wire [ADDR_WIDTH-1:0]    addr,
    input  wire [DATA_WIDTH-1:0]    din,
    output reg  [DATA_WIDTH-1:0]    dout
);
    reg [DATA_WIDTH-1:0] mem [0:(1<<ADDR_WIDTH)-1];

    always @(posedge clk) begin
        if (ce) begin
            if (we) mem[addr] <= din;
            dout <= mem[addr];
        end
    end
endmodule

//==============================================================================
// 2-Port SRAM
//==============================================================================
module sram_2p #(
    parameter ADDR_WIDTH = 6,
    parameter DATA_WIDTH = 16
)(
    input  wire                     clka,
    input  wire                     cea,
    input  wire                     wea,
    input  wire [ADDR_WIDTH-1:0]    addra,
    input  wire [DATA_WIDTH-1:0]    dina,
    output reg  [DATA_WIDTH-1:0]    douta,

    input  wire                     clkb,
    input  wire                     ceb,
    input  wire                     web,
    input  wire [ADDR_WIDTH-1:0]    addrb,
    input  wire [DATA_WIDTH-1:0]    dinb,
    output reg  [DATA_WIDTH-1:0]    doutb
);
    reg [DATA_WIDTH-1:0] mem [0:(1<<ADDR_WIDTH)-1];

    always @(posedge clka) begin
        if (cea) begin
            if (wea) mem[addra] <= dina;
            douta <= mem[addra];
        end
    end

    always @(posedge clkb) begin
        if (ceb) begin
            if (web) mem[addrb] <= dinb;
            doutb <= mem[addrb];
        end
    end
endmodule

//==============================================================================
// SMS-style Wrapper – 1-port (muxes functional vs at-speed MBIST)
//==============================================================================
module sms_wrapper_1p #(
    parameter ADDR_WIDTH = 6,
    parameter DATA_WIDTH = 16
)(
    // Functional
    input  wire                     func_clk,
    input  wire                     func_ce,
    input  wire                     func_we,
    input  wire [ADDR_WIDTH-1:0]    func_addr,
    input  wire [DATA_WIDTH-1:0]    func_din,
    output wire [DATA_WIDTH-1:0]    func_dout,

    // Test (at-speed)
    input  wire                     test_mode,
    input  wire                     test_clk,     // at-speed clock for MBIST
    input  wire                     test_ce,
    input  wire                     test_we,
    input  wire [ADDR_WIDTH-1:0]    test_addr,
    input  wire [DATA_WIDTH-1:0]    test_din,
    output wire [DATA_WIDTH-1:0]    test_dout
);
    wire                     mem_clk  = test_mode ? test_clk  : func_clk;
    wire                     mem_ce   = test_mode ? test_ce   : func_ce;
    wire                     mem_we   = test_mode ? test_we   : func_we;
    wire [ADDR_WIDTH-1:0]    mem_addr = test_mode ? test_addr : func_addr;
    wire [DATA_WIDTH-1:0]    mem_din  = test_mode ? test_din  : func_din;
    wire [DATA_WIDTH-1:0]    mem_dout;

    assign func_dout = mem_dout;
    assign test_dout = mem_dout;

    sram_1p #(.ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH)) u_sram (
        .clk (mem_clk),
        .ce  (mem_ce),
        .we  (mem_we),
        .addr(mem_addr),
        .din (mem_din),
        .dout(mem_dout)
    );
endmodule

//==============================================================================
// SMS-style Wrapper – 2-port
//==============================================================================
module sms_wrapper_2p #(
    parameter ADDR_WIDTH = 6,
    parameter DATA_WIDTH = 16
)(
    // Functional ports
    input  wire                     func_clka,
    input  wire                     func_cea,
    input  wire                     func_wea,
    input  wire [ADDR_WIDTH-1:0]    func_addra,
    input  wire [DATA_WIDTH-1:0]    func_dina,
    output wire [DATA_WIDTH-1:0]    func_douta,

    input  wire                     func_clkb,
    input  wire                     func_ceb,
    input  wire                     func_web,
    input  wire [ADDR_WIDTH-1:0]    func_addrb,
    input  wire [DATA_WIDTH-1:0]    func_dinb,
    output wire [DATA_WIDTH-1:0]    func_doutb,

    // Test (uses Port A at-speed)
    input  wire                     test_mode,
    input  wire                     test_clk,
    input  wire                     test_ce,
    input  wire                     test_we,
    input  wire [ADDR_WIDTH-1:0]    test_addr,
    input  wire [DATA_WIDTH-1:0]    test_din,
    output wire [DATA_WIDTH-1:0]    test_dout
);
    wire                     mem_clka  = test_mode ? test_clk  : func_clka;
    wire                     mem_cea   = test_mode ? test_ce   : func_cea;
    wire                     mem_wea   = test_mode ? test_we   : func_wea;
    wire [ADDR_WIDTH-1:0]    mem_addra = test_mode ? test_addr : func_addra;
    wire [DATA_WIDTH-1:0]    mem_dina  = test_mode ? test_din  : func_dina;
    wire [DATA_WIDTH-1:0]    mem_douta;

    assign func_douta = mem_douta;
    assign test_dout  = mem_douta;

    sram_2p #(.ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH)) u_sram (
        .clka (mem_clka),
        .cea  (mem_cea),
        .wea  (mem_wea),
        .addra(mem_addra),
        .dina (mem_dina),
        .douta(mem_douta),

        .clkb (func_clkb),
        .ceb  (func_ceb),
        .web  (func_web),
        .addrb(func_addrb),
        .dinb (func_dinb),
        .doutb(func_doutb)
    );
endmodule

//==============================================================================
// Simplified SMS Processor (runs a basic March-like sequence at-speed)
//==============================================================================
module sms_processor #(
    parameter ADDR_WIDTH = 6,
    parameter DATA_WIDTH = 16
)(
    input  wire                     clk,          // at-speed clock
    input  wire                     rst,          // active high

    input  wire                     bist_enable,
    input  wire                     bist_start,
    output reg                      bist_done,
    output reg                      bist_fail,

    output reg                      test_mode,
    output reg                      test_ce,
    output reg                      test_we,
    output reg  [ADDR_WIDTH-1:0]    test_addr,
    output reg  [DATA_WIDTH-1:0]    test_din,
    input  wire [DATA_WIDTH-1:0]    test_dout
);
    typedef enum logic [1:0] {IDLE, WRITE, READ, DONE} state_t;
    state_t state;
    reg [ADDR_WIDTH-1:0] addr_cnt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= IDLE;
            bist_done <= 1'b0;
            bist_fail <= 1'b0;
            test_mode <= 1'b0;
            test_ce   <= 1'b0;
            test_we   <= 1'b0;
            addr_cnt  <= '0;
        end else begin
            case (state)
                IDLE: begin
                    bist_done <= 1'b0;
                    bist_fail <= 1'b0;
                    test_mode <= bist_enable;
                    if (bist_enable && bist_start) begin
                        state    <= WRITE;
                        addr_cnt <= '0;
                        test_ce  <= 1'b1;
                    end
                end
                WRITE: begin
                    test_we   <= 1'b1;
                    test_addr <= addr_cnt;
                    test_din  <= {DATA_WIDTH{1'b1}} ^ {{(DATA_WIDTH-ADDR_WIDTH){1'b0}}, addr_cnt};
                    if (addr_cnt == (1<<ADDR_WIDTH)-1) begin
                        state    <= READ;
                        addr_cnt <= '0;
                    end else
                        addr_cnt <= addr_cnt + 1;
                end
                READ: begin
                    test_we   <= 1'b0;
                    test_addr <= addr_cnt;
                    if (test_dout !== ({DATA_WIDTH{1'b1}} ^ {{(DATA_WIDTH-ADDR_WIDTH){1'b0}}, addr_cnt}))
                        bist_fail <= 1'b1;
                    if (addr_cnt == (1<<ADDR_WIDTH)-1) begin
                        state     <= DONE;
                        bist_done <= 1'b1;
                        test_ce   <= 1'b0;
                    end else
                        addr_cnt <= addr_cnt + 1;
                end
                DONE: state <= IDLE;
            endcase
        end
    end
endmodule

//==============================================================================
// Simple TAP Controller (IR=4, one TDR for SMS control/status)
//==============================================================================
module simple_tap (
    input  wire         tck,
    input  wire         trst,         // active low
    input  wire         tms,
    input  wire         tdi,
    output reg          tdo,
    output reg          tdo_oe,

    // SMS control / status
    output reg  [7:0]   sms_ctrl,     // [0]=enable, [1]=start, [7:4]=select
    input  wire [7:0]   sms_status    // [0]=done, [1]=fail, ...
);
    // TAP states (simplified)
    typedef enum logic [3:0] {
        TLRESET, IDLE, DRSEL, DRCAP, DRSHIFT, DREXIT1, DRPAUSE, DREXIT2, DRUPD,
        IRSEL, IRCAP, IRSHIFT, IREXIT1, IRPAUSE, IREXIT2, IRUPD
    } tap_state_t;

    tap_state_t state, next_state;
    reg [3:0] ir;
    reg [7:0] dr;
    reg [2:0] ir_cnt, dr_cnt;

    always @(posedge tck or negedge trst) begin
        if (!trst)
            state <= TLRESET;
        else
            state <= next_state;
    end

    always @* begin
        next_state = state;
        case (state)
            TLRESET: next_state = tms ? TLRESET : IDLE;
            IDLE:    next_state = tms ? DRSEL   : IDLE;
            DRSEL:   next_state = tms ? IRSEL   : DRCAP;
            DRCAP:   next_state = tms ? DREXIT1 : DRSHIFT;
            DRSHIFT: next_state = tms ? DREXIT1 : DRSHIFT;
            DREXIT1: next_state = tms ? DRUPD   : DRPAUSE;
            DRPAUSE: next_state = tms ? DREXIT2 : DRPAUSE;
            DREXIT2: next_state = tms ? DRUPD   : DRSHIFT;
            DRUPD:   next_state = tms ? DRSEL   : IDLE;
            IRSEL:   next_state = tms ? TLRESET : IRCAP;
            IRCAP:   next_state = tms ? IREXIT1 : IRSHIFT;
            IRSHIFT: next_state = tms ? IREXIT1 : IRSHIFT;
            IREXIT1: next_state = tms ? IRUPD   : IRPAUSE;
            IRPAUSE: next_state = tms ? IREXIT2 : IRPAUSE;
            IREXIT2: next_state = tms ? IRUPD   : IRSHIFT;
            IRUPD:   next_state = tms ? DRSEL   : IDLE;
            default: next_state = TLRESET;
        endcase
    end

    // IR / DR shift
    always @(posedge tck or negedge trst) begin
        if (!trst) begin
            ir      <= 4'h0;
            dr      <= 8'h0;
            ir_cnt  <= 0;
            dr_cnt  <= 0;
            tdo     <= 1'b0;
            tdo_oe  <= 1'b0;
            sms_ctrl<= 8'h0;
        end else begin
            tdo_oe <= 1'b0;
            case (state)
                IRSHIFT: begin
                    tdo_oe <= 1'b1;
                    tdo    <= ir[0];
                    ir     <= {tdi, ir[3:1]};
                end
                DRSHIFT: begin
                    tdo_oe <= 1'b1;
                    tdo    <= dr[0];
                    dr     <= {tdi, dr[7:1]};
                end
                DRUPD: begin
                    if (ir == 4'h1)          // SMS control instruction
                        sms_ctrl <= dr;
                end
                default: ;
            endcase

            // Capture status into DR when entering DRSHIFT for status instruction
            if (state == DRCAP && ir == 4'h2)
                dr <= sms_status;
        end
    end
endmodule

//==============================================================================
// Top: SMS inserted 1P + 2P SRAMs + TAP
//==============================================================================
module sms_inserted_top (
    input  wire         tck,
    input  wire         trst,         // active low
    input  wire         tms,
    input  wire         tdi,
    output wire         tdo,
    output wire         tdo_oe,

    input  wire         func_clk      // functional / at-speed clock
);
    // SMS control from TAP
    wire [7:0] sms_ctrl;
    wire [7:0] sms_status;

    simple_tap u_tap (
        .tck       (tck),
        .trst      (trst),
        .tms       (tms),
        .tdi       (tdi),
        .tdo       (tdo),
        .tdo_oe    (tdo_oe),
        .sms_ctrl  (sms_ctrl),
        .sms_status(sms_status)
    );

    // At-speed MBIST clock is the functional clock
    wire bist_clk = func_clk;
    wire bist_rst = !trst;            // active-high reset for processors while TRST asserted

    // Processor 0 – 1-port SRAM
    wire test_mode_1p, test_ce_1p, test_we_1p;
    wire [5:0] test_addr_1p;
    wire [15:0] test_din_1p, test_dout_1p;
    wire done_1p, fail_1p;

    sms_processor #(.ADDR_WIDTH(6), .DATA_WIDTH(16)) u_proc_1p (
        .clk        (bist_clk),
        .rst        (bist_rst),
        .bist_enable(sms_ctrl[0]),
        .bist_start (sms_ctrl[1] && (sms_ctrl[7:4]==4'h0)),
        .bist_done  (done_1p),
        .bist_fail  (fail_1p),
        .test_mode  (test_mode_1p),
        .test_ce    (test_ce_1p),
        .test_we    (test_we_1p),
        .test_addr  (test_addr_1p),
        .test_din   (test_din_1p),
        .test_dout  (test_dout_1p)
    );

    sms_wrapper_1p #(.ADDR_WIDTH(6), .DATA_WIDTH(16)) u_wrap_1p (
        .func_clk   (func_clk),
        .func_ce    (1'b0),
        .func_we    (1'b0),
        .func_addr  (6'h0),
        .func_din   (16'h0),
        .func_dout  (),
        .test_mode  (test_mode_1p),
        .test_clk   (bist_clk),
        .test_ce    (test_ce_1p),
        .test_we    (test_we_1p),
        .test_addr  (test_addr_1p),
        .test_din   (test_din_1p),
        .test_dout  (test_dout_1p)
    );

    // Processor 1 – 2-port SRAM
    wire test_mode_2p, test_ce_2p, test_we_2p;
    wire [5:0] test_addr_2p;
    wire [15:0] test_din_2p, test_dout_2p;
    wire done_2p, fail_2p;

    sms_processor #(.ADDR_WIDTH(6), .DATA_WIDTH(16)) u_proc_2p (
        .clk        (bist_clk),
        .rst        (bist_rst),
        .bist_enable(sms_ctrl[0]),
        .bist_start (sms_ctrl[1] && (sms_ctrl[7:4]==4'h1)),
        .bist_done  (done_2p),
        .bist_fail  (fail_2p),
        .test_mode  (test_mode_2p),
        .test_ce    (test_ce_2p),
        .test_we    (test_we_2p),
        .test_addr  (test_addr_2p),
        .test_din   (test_din_2p),
        .test_dout  (test_dout_2p)
    );

    sms_wrapper_2p #(.ADDR_WIDTH(6), .DATA_WIDTH(16)) u_wrap_2p (
        .func_clka  (func_clk),
        .func_cea   (1'b0),
        .func_wea   (1'b0),
        .func_addra (6'h0),
        .func_dina  (16'h0),
        .func_douta (),
        .func_clkb  (func_clk),
        .func_ceb   (1'b0),
        .func_web   (1'b0),
        .func_addrb (6'h0),
        .func_dinb  (16'h0),
        .func_doutb (),
        .test_mode  (test_mode_2p),
        .test_clk   (bist_clk),
        .test_ce    (test_ce_2p),
        .test_we    (test_we_2p),
        .test_addr  (test_addr_2p),
        .test_din   (test_din_2p),
        .test_dout  (test_dout_2p)
    );

    // Status back to TAP
    assign sms_status = {6'h0, fail_1p | fail_2p, done_1p | done_2p};
endmodule
