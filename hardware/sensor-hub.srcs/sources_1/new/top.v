`timescale 1ns / 1ps
module top (
    input  clk,
    input  resetn,
    output trap_led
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
    assign trap_led = trap;

    // bridge <-> BRAM
    wire        ena;
    wire [3:0]  wea;
    wire [31:0] addra;
    wire [31:0] dina;
    wire [31:0] douta;

    // ---- PicoRV32 ----
    picorv32 cpu (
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

    // ---- Bridge ----
    cpu_bram_bridge bridge (
        .clock      (clk),
        
        .mem_valid  (mem_valid),
        .mem_instr  (mem_instr),
        .mem_addr   (mem_addr),
        .mem_wdata  (mem_wdata),
        .mem_wstrb  (mem_wstrb),
        
        .mem_rdata  (mem_rdata),
        .mem_ready  (mem_ready),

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

endmodule