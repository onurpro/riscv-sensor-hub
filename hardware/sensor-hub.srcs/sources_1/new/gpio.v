`timescale 1ns / 1ps

// Memory-mapped GPIO peripheral. Zero-wait-state: mem_ready follows
// mem_valid combinationally, same cycle -- no FSM needed since a
// register write/read has no memory latency to wait on.
//
// Register map (word offset from the GPIO base address):
//   0x0 (addr[2]=0) : LED output register, read/write, byte-strobed
//   0x4 (addr[2]=1) : switch input register, read-only
module gpio(
    input         clock,

    input         mem_valid,
    input  [31:0] mem_addr,
    input  [31:0] mem_wdata,
    input  [3:0]  mem_wstrb,
    output [31:0] mem_rdata,
    output        mem_ready,

    input  [15:0] sw,
    output [15:1] led
    );

    reg [31:0] led_reg;

    wire sw_sel = mem_addr[2];

    always @(posedge clock) begin
        if (mem_valid && !sw_sel) begin
            if (mem_wstrb[0]) led_reg[7:0]   <= mem_wdata[7:0];
            if (mem_wstrb[1]) led_reg[15:8]  <= mem_wdata[15:8];
            if (mem_wstrb[2]) led_reg[23:16] <= mem_wdata[23:16];
            if (mem_wstrb[3]) led_reg[31:24] <= mem_wdata[31:24];
        end
    end

    assign led = led_reg[15:1];

    assign mem_rdata = sw_sel ? {16'b0, sw} : led_reg;
    assign mem_ready = mem_valid;

endmodule
