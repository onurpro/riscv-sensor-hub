`timescale 1ns / 1ps

// Memory-mapped free-running microsecond timer. Zero-wait-state like
// gpio.v: mem_ready follows mem_valid combinationally.
//
// A prescaler divides the system clock down to 1 MHz so COUNT ticks in
// microseconds. Firmware then never has to convert cycles to time,
// which on RV32I (no MUL/DIV) would mean software division. A 32-bit
// microsecond count wraps every ~71.6 minutes; firmware measures
// intervals as (now - start) in unsigned arithmetic, which stays
// correct across a wrap as long as the interval is shorter than that.
//
// Register map (word offset from the timer base address):
//   0x0 (addr[3:2]=00) : COUNT, read-only, microseconds since reset
//   other offsets      : read as 0, writes ignored
module timer #(
    parameter CLK_FREQ = 100_000_000 // Clock Frequency
)(
    input         clock,
    input         resetn,

    input         mem_valid,
    input  [31:0] mem_addr,
    output [31:0] mem_rdata,
    output        mem_ready
);

    localparam integer TICKS_PER_US = CLK_FREQ / 1_000_000; // = 100
    localparam integer PRE_WIDTH    = $clog2(TICKS_PER_US); // = 7 
    // $clog2 is used to find the minimum required bits to represent 100

    localparam REG_COUNT = 2'b00;

    wire [1:0] reg_sel = mem_addr[3:2];

    reg [PRE_WIDTH-1:0] prescaler = 0; // count clock cycles 0..99
    reg [31:0]          count     = 0; // count microseconds

    always @(posedge clock) begin
        if (!resetn) begin // Reset timer alongside CPU
            prescaler <= 0;
            count     <= 0;
        end else if (prescaler == TICKS_PER_US - 1) begin // prescaler has hit 99
            prescaler <= 0; // reset to 0
            count     <= count + 1'b1; // add 1 to the counter
        end else begin // prescaler hasn't hit 99
            prescaler <= prescaler + 1'b1; // increment prescaler
        end
    end

    assign mem_rdata = (reg_sel == REG_COUNT) ? count : 32'b0;
    assign mem_ready = mem_valid;

endmodule
