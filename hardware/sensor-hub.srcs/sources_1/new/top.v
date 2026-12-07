`timescale 1ns / 1ps
module top (
    input  clk,
    input  resetn,
    output led16_r,
    output led16_g,
    output led16_b,

    input  [15:0] sw,
    output [15:0] led,

    output [6:0]  seg,
    output        dp,
    output [7:0]  an,

    output        uart_txd,
    input         uart_rxd,
    
    output acl_sclk,
    output acl_mosi,
    input acl_miso,
    output acl_csn,
    
    inout tmp_scl,
    inout tmp_sda
);

    // ---- Internal nets: glue between submodules ----
    // PicoRV32 <-> bridge  (the mem_* bus)
    //   declare wires for: mem_valid, mem_instr, mem_addr, mem_wdata,
    //   mem_wstrb, mem_rdata, mem_ready  -- mind the widths
    wire        mem_valid;
    wire        mem_instr;
    wire        mem_ready;
    
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    wire [31:0] mem_rdata;


    wire        trap;
    assign led16_r = trap;
    assign led16_g = 1'b0;
    assign led16_b = 1'b0;

    // mem_bus <-> BRAM bridge
    wire        bram_valid;
    wire [31:0] bram_rdata;
    wire        bram_ready;

    // mem_bus <-> GPIO
    wire        gpio_valid;
    wire [31:0] gpio_rdata;
    wire        gpio_ready;

    // mem_bus <-> UART
    wire        uart_valid;
    wire [31:0] uart_rdata;
    wire        uart_ready;

    // mem_bus <-> timer
    wire        timer_valid;
    wire [31:0] timer_rdata;
    wire        timer_ready;
    
    // mem_bus <-> spi
    wire        spi_valid;
    wire [31:0] spi_rdata;
    wire        spi_ready;
    
    // mem_bus <-> i2c
    wire        i2c_valid;
    wire [31:0] i2c_rdata;
    wire        i2c_ready;

    // bridge <-> BRAM
    wire        ena;
    wire [3:0]  wea;
    wire [31:0] addra;
    wire [31:0] dina;
    wire [31:0] douta;

    // ---- PicoRV32 ----
    picorv32 #(
        .ENABLE_FAST_MUL    (1),
        .ENABLE_DIV         (1)
    ) cpu (
        .clk        (clk),
        .resetn     (resetn),
        
        .mem_valid  (mem_valid),
        .mem_instr  (mem_instr),
        .mem_ready  (mem_ready),
        
        .mem_addr   (mem_addr),
        .mem_wdata  (mem_wdata),
        .mem_wstrb  (mem_wstrb),
        .mem_rdata  (mem_rdata),

        .trap       (trap)
    );

    // ---- Bus ----
    mem_bus bus (
        .mem_valid  (mem_valid),
        .mem_addr   (mem_addr),
        .mem_rdata  (mem_rdata),
        .mem_ready  (mem_ready),

        .bram_valid (bram_valid),
        .bram_rdata (bram_rdata),
        .bram_ready (bram_ready),

        .gpio_valid (gpio_valid),
        .gpio_rdata (gpio_rdata),
        .gpio_ready (gpio_ready),

        .uart_valid (uart_valid),
        .uart_rdata (uart_rdata),
        .uart_ready (uart_ready),

        .timer_valid(timer_valid),
        .timer_rdata(timer_rdata),
        .timer_ready(timer_ready),
        
        .spi_valid (spi_valid),
        .spi_rdata (spi_rdata),
        .spi_ready  (spi_ready),

        .i2c_valid  (i2c_valid),
        .i2c_rdata  (i2c_rdata),
        .i2c_ready  (i2c_ready)
    );

    // ---- Bridge ----
    cpu_bram_bridge bridge (
        .clock      (clk),

        .mem_valid  (bram_valid),
        .mem_instr  (mem_instr),
        .mem_addr   (mem_addr),
        .mem_wdata  (mem_wdata),
        .mem_wstrb  (mem_wstrb),

        .mem_rdata  (bram_rdata),
        .mem_ready  (bram_ready),

        .douta      (douta),
        .addra      (addra),
        .dina       (dina),
        .wea        (wea),
        .ena        (ena)
    );

    // ---- BRAM ----
    blk_mem bram (
        .clka  (clk),
        .ena   (ena),
        .wea   (wea),
        .addra (addra),
        .dina  (dina),
        .douta (douta)
    );

    // ---- GPIO ----
    gpio gpio (
        .clock      (clk),

        .mem_valid  (gpio_valid),
        .mem_addr   (mem_addr),
        .mem_wdata  (mem_wdata),
        .mem_wstrb  (mem_wstrb),
        .mem_rdata  (gpio_rdata),
        .mem_ready  (gpio_ready),

        .sw         (sw),
        .led        (led),

        .seg        (seg),
        .dp         (dp),
        .an         (an)
    );

    // ---- UART ----
    uart uart (
        .clock      (clk),

        .mem_valid  (uart_valid),
        .mem_addr   (mem_addr),
        .mem_wdata  (mem_wdata),
        .mem_wstrb  (mem_wstrb),
        .mem_rdata  (uart_rdata),
        .mem_ready  (uart_ready),

        .txd        (uart_txd),
        .rxd        (uart_rxd)
    );

    // ---- Timer ----
    timer timer (
        .clock      (clk),
        .resetn     (resetn),

        .mem_valid  (timer_valid),
        .mem_addr   (mem_addr),
        .mem_rdata  (timer_rdata),
        .mem_ready  (timer_ready)
    );
    
    // ---- SPI ----
    spi spi (
        .clock (clk),
        .resetn (resetn),
        
        .mem_valid (spi_valid),
        .mem_addr  (mem_addr),
        .mem_wdata (mem_wdata),
        .mem_wstrb (mem_wstrb),
        .mem_rdata (spi_rdata),
        .mem_ready (spi_ready),
        
        .sclk (acl_sclk),
        .mosi (acl_mosi),
        .miso (acl_miso),
        .cs_n (acl_csn)
    );
    
    i2c i2c (
        .clock (clk),
        .resetn (resetn),
        
        .mem_valid (i2c_valid),
        .mem_addr (mem_addr),
        .mem_wdata (mem_wdata),
        .mem_wstrb (mem_wstrb),
        .mem_rdata (i2c_rdata),
        .mem_ready (i2c_ready),
        
        .scl (tmp_scl),
        .sda (tmp_sda)
    );

endmodule