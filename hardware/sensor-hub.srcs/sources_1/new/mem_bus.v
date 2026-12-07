`timescale 1ns / 1ps

// Address-decoded bus: routes the CPU's mem_* transaction to the peripheral
// selected by the high address bits, and muxes the response back.
//
// Address map (byte addresses):
//   0x0000_0000 - 0x0FFF_FFFF : BRAM
//   0x1000_0000 - 0x1FFF_FFFF : GPIO
//   0x2000_0000 - 0x2FFF_FFFF : UART
//   0x3000_0000 - 0x3FFF_FFFF : TIMER
//   0x4000_0000 - 0x4FFF_FFFF : SPI
//
// PicoRV32 holds mem_addr/mem_wstrb/mem_wdata stable for the whole
// transaction until it sees mem_ready, so the decode can be purely
// combinational -- no need to latch which target was selected.
module mem_bus(
    // CPU side
    input           mem_valid,
    input   [31:0]  mem_addr,
    output  [31:0]  mem_rdata,
    output          mem_ready,

    // BRAM bridge side
    output          bram_valid,
    input   [31:0]  bram_rdata,
    input           bram_ready,

    // GPIO side
    output          gpio_valid,
    input  [31:0]   gpio_rdata,
    input           gpio_ready,

    // UART side
    output          uart_valid,
    input   [31:0]  uart_rdata,
    input           uart_ready,

    // TIMER side
    output          timer_valid,
    input   [31:0]  timer_rdata,
    input           timer_ready,
    
    // SPI side
    output          spi_valid,
    input   [31:0]  spi_rdata,        
    input           spi_ready,
    
    // I2C side
    output          i2c_valid,
    input   [31:0]  i2c_rdata,
    input           i2c_ready
    );

    wire bram_sel = (mem_addr[31:28] == 4'h0);
    wire gpio_sel = (mem_addr[31:28] == 4'h1);
    wire uart_sel = (mem_addr[31:28] == 4'h2);
    wire timer_sel = (mem_addr[31:28] == 4'h3);
    wire spi_sel = (mem_addr[31:28] == 4'h4);
    wire i2c_sel = (mem_addr[31:28] == 4'h5);

    assign bram_valid = mem_valid && bram_sel;
    assign gpio_valid = mem_valid && gpio_sel;
    assign uart_valid = mem_valid && uart_sel;
    assign timer_valid = mem_valid && timer_sel;
    assign spi_valid = mem_valid && spi_sel;
    assign i2c_valid = mem_valid && i2c_sel;

    assign mem_rdata = gpio_sel ? gpio_rdata :
                        uart_sel ? uart_rdata :
                        timer_sel ? timer_rdata :
                        spi_sel ? spi_rdata :
                        i2c_sel ? i2c_rdata :
                                   bram_rdata;
                                   
    assign mem_ready = gpio_sel ? gpio_ready :
                        uart_sel ? uart_ready :
                        timer_sel ? timer_ready :
                        spi_sel ? spi_ready :
                        i2c_sel ? i2c_ready :
                                   bram_ready;

endmodule
