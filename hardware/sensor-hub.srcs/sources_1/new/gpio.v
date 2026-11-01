`timescale 1ns / 1ps

// Memory-mapped GPIO peripheral. Zero-wait-state: mem_ready follows
// mem_valid combinationally, same cycle -- no FSM needed since a
// register write/read has no memory latency to wait on.
//
// Register map (word offset from the GPIO base address):
//   0x0 (addr[3:2]=00) : LED output register, read/write, byte-strobed
//   0x4 (addr[3:2]=01) : switch input register, read-only
//   0x8 (addr[3:2]=10) : 7-seg display register, write-only, byte-strobed
//                         (8 x 4-bit hex nibbles, digit0 = bits[3:0])
module gpio(
    input         clock,

    input         mem_valid,
    input  [31:0] mem_addr,
    input  [31:0] mem_wdata,
    input  [3:0]  mem_wstrb,
    output [31:0] mem_rdata,
    output        mem_ready,

    input  [15:0] sw,
    output [15:0] led,

    output [6:0]  seg,
    output        dp,
    output [7:0]  an
    );

    localparam REG_LED  = 2'b00;
    localparam REG_SW   = 2'b01;
    localparam REG_SSEG = 2'b10;

    wire [1:0] reg_sel = mem_addr[3:2];

    reg [31:0] led_reg;
    reg [31:0] sseg_reg;

    always @(posedge clock) begin
        if (mem_valid && reg_sel == REG_LED) begin
            if (mem_wstrb[0]) led_reg[7:0]   <= mem_wdata[7:0];
            if (mem_wstrb[1]) led_reg[15:8]  <= mem_wdata[15:8];
            if (mem_wstrb[2]) led_reg[23:16] <= mem_wdata[23:16];
            if (mem_wstrb[3]) led_reg[31:24] <= mem_wdata[31:24];
        end
        if (mem_valid && reg_sel == REG_SSEG) begin
            if (mem_wstrb[0]) sseg_reg[7:0]   <= mem_wdata[7:0];
            if (mem_wstrb[1]) sseg_reg[15:8]  <= mem_wdata[15:8];
            if (mem_wstrb[2]) sseg_reg[23:16] <= mem_wdata[23:16];
            if (mem_wstrb[3]) sseg_reg[31:24] <= mem_wdata[31:24];
        end
    end

    assign led = led_reg[15:0];

    assign mem_rdata = (reg_sel == REG_SW)   ? {16'b0, sw} :
                        (reg_sel == REG_SSEG) ? sseg_reg :
                                                 led_reg;
    assign mem_ready = mem_valid;

    sseg_driver sseg (
        .clock  (clock),
        .digits (sseg_reg),
        .seg    (seg),
        .dp     (dp),
        .an     (an)
    );

endmodule
