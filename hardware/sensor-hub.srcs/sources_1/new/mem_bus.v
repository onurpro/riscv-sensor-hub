`timescale 1ns / 1ps

// Address-decoded bus: routes the CPU's mem_* transaction to the peripheral
// selected by the high address bits, and muxes the response back.
//
// Address map (byte addresses):
//   0x0000_0000 - 0x0FFF_FFFF : BRAM
//   0x1000_0000 - 0x1FFF_FFFF : GPIO
//
// PicoRV32 holds mem_addr/mem_wstrb/mem_wdata stable for the whole
// transaction until it sees mem_ready, so the decode can be purely
// combinational -- no need to latch which target was selected.
module mem_bus(
    // CPU side
    input         mem_valid,
    input  [31:0] mem_addr,
    output [31:0] mem_rdata,
    output        mem_ready,

    // BRAM bridge side
    output        bram_valid,
    input  [31:0] bram_rdata,
    input         bram_ready,

    // GPIO side
    output        gpio_valid,
    input  [31:0] gpio_rdata,
    input         gpio_ready
    );

    wire bram_sel = (mem_addr[31:28] == 4'h0);
    wire gpio_sel = (mem_addr[31:28] == 4'h1);

    assign bram_valid = mem_valid && bram_sel;
    assign gpio_valid = mem_valid && gpio_sel;

    assign mem_rdata = gpio_sel ? gpio_rdata : bram_rdata;
    assign mem_ready = gpio_sel ? gpio_ready : bram_ready;

endmodule
