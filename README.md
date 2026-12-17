# snps_sms_example
snps sms example
Created a clean educational SMS-style insertion example with 1-port and 2-port SRAMs, TAP controller, and at-speed MBIST clock, plus a matching CSV-driven testbench.
Design Highlights ()

1-port and 2-port SRAMs with SMS-style wrappers that mux between functional and at-speed test paths.
Simplified SMS processors that run a basic March-like sequence when enabled/started.
Simple TAP controller (IR=4) that exposes an SMS control/status TDR.
At-speed MBIST: the functional clock (func_clk) is used as the MBIST clock when test mode is asserted.
TRST is active-low and named trst (not trst_n).

Testbench Highlights ()

Defaults: trst=0, tms=1, tdi=0, tck=0.
Function clock: configurable period via +func_period= (default 1 ns).
TCK: configurable period via +tck_period= (default 100 ns).
Fraction: configurable via +fraction= (default 0.1).
CSV: default  via +csv=, columns step,TRST,TMS,TDI,TDO,MASK,Repeat_cyc, skips header.
On negedge TCK → wait fraction → apply trst/tms → if MASK high, compare tdo and issue `uvm_error on mismatch (does not look at tdo_oe).
On next posedge TCK → wait fraction → apply tdi.
Repeats the above for Repeat_cyc-1 additional cycles.
VCD dump enabled (sms_inserted_tb.vcd).

Example run command
Bash
vsim -c sms_inserted_tb -do "run -all" \
     +func_period=1.0 +tck_period=100.0 +fraction=0.1 +csv=test_sequence.csv
(or equivalent with your preferred simulator). The design is an educational model of the SMS hierarchy (wrappers + processors + TAP), not a full proprietary SMS implementation.
