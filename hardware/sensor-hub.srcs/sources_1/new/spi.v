`timescale 1ns / 1ps

// Memory-mapped SPI controller (master), mode 0, MSB first, one byte per
// transfer. Zero-wait-state bus interface like gpio.v/uart.v: software
// polls STATUS.busy instead of the bus stalling.
//
// Register map (word offset from the SPI base address, 0x40000000):
//   0x0 (addr[3:2]=00) : DATA
//                          write: load byte, start an 8-bit transfer.
//                                 Ignored while STATUS.busy is set.
//                          read : byte received during the last transfer.
//   0x4 (addr[3:2]=01) : STATUS, read-only. bit0 = busy.
//   0x8 (addr[3:2]=10) : CS, read/write. bit0 = level driven on cs_n.
//                          Resets to 1 (deselected). Firmware holds it low
//                          for a whole multi-byte transaction.
//
// Mode 0 timing, one byte (SCLK_HALF system clocks per half period):
//
//   cs_n  ‾‾\_____________________________________________/‾‾  (firmware)
//   sclk  ____/‾‾\__/‾‾\__/‾‾\__/‾‾\__/‾‾\__/‾‾\__/‾‾\__/‾‾\____
//   mosi  ==X  b7 X  b6 X  b5 X  b4 X  b3 X  b2 X  b1 X  b0 X====
//             ^     ^     ^ ...                       ^
//             sample MISO on each rising edge (8 times)
//   MOSI changes on falling edges; b7 must be on MOSI before the
//   first rising edge, i.e. as soon as the transfer starts.
//   After the 8th rising edge, wait one more half period, drive SCLK
//   low again, then clear busy.
module spi #(
    parameter CLK_FREQ  = 100_000_000,
    parameter SCLK_FREQ = 1_000_000      // ADXL362 allows up to 8 MHz; 1 MHz is relaxed
)(
    input         clock,
    input         resetn,

    input         mem_valid,
    input  [31:0] mem_addr,
    input  [31:0] mem_wdata,
    input  [3:0]  mem_wstrb,
    output [31:0] mem_rdata,
    output        mem_ready,

    output        sclk,
    output        mosi,
    input         miso,
    output        cs_n
);

    // System clocks per SCLK half period: 100e6 / 1e6 / 2 = 50.
    localparam integer SCLK_HALF = CLK_FREQ / SCLK_FREQ / 2;
    localparam integer CNT_WIDTH = $clog2(SCLK_HALF);

    localparam REG_DATA   = 2'b00;
    localparam REG_STATUS = 2'b01;
    localparam REG_CS     = 2'b10;

    wire [1:0] reg_sel = mem_addr[3:2];

    // ---------------------------------------------------------------
    // Chip select register
    // ---------------------------------------------------------------
    reg cs_reg = 1'b1;
    
    always @(posedge clock) begin
        if (!resetn) 
            cs_reg <= 1'b1;
        else if (mem_valid && reg_sel == REG_CS && mem_wstrb[0]) 
            cs_reg <= mem_wdata[0];
    end

    assign cs_n = cs_reg;

    // ---------------------------------------------------------------
    // Transfer engine
    // ---------------------------------------------------------------
    localparam S_IDLE = 1'b0, S_XFER = 1'b1;

    reg                 state    = S_IDLE;
    reg [CNT_WIDTH-1:0] counter;          // counts system clocks within a half period
    reg [3:0]           edge_cnt;         // counts SCLK edges: 16 per byte (8 rising + 8 falling)
    reg [7:0]           tx_shift;         // MSB is what's on MOSI
    reg [7:0]           rx_shift;         // MISO bits shift in at the LSB
    reg [7:0]           rx_data;          // last completed byte, read via DATA
    reg                 sclk_reg = 1'b0;  // mode 0: idles low
    reg                 busy     = 1'b0;

    wire start = mem_valid && (reg_sel == REG_DATA) && mem_wstrb[0] && !busy;

    always @(posedge clock) begin
        if (!resetn) begin
            state <= S_IDLE;
            sclk_reg <= 1'b0;
            busy <= 1'b0;
        end else begin
            case (state)
                S_IDLE: begin
                    sclk_reg <= 1'b0;
                    busy <= 1'b0;
                    if (start) begin
                        tx_shift <= mem_wdata[7:0];
                        counter <= 0;
                        edge_cnt <= 0;
                        busy <= 1'b1;
                        state <= S_XFER;
                    end
                end

                S_XFER: begin 
                    if (counter == SCLK_HALF - 1) begin
                        counter <= 0;
                        sclk_reg <= ~sclk_reg;
                        edge_cnt <= edge_cnt + 1'b1;
                        
                        if (sclk_reg == 1'b0) begin
                            // Rising Edge
                            rx_shift <= {rx_shift[6:0], miso};
                        end else begin
                            // Falling Edge
                            tx_shift <= tx_shift << 1;
                            
                            if (edge_cnt == 4'd15) begin
                                rx_data <= rx_shift;
                                busy <= 1'b0;
                                state <= S_IDLE;
                            end
                        end 
                    end else counter <= counter + 1'b1;
                end
            endcase
        end
    end

    assign sclk = sclk_reg;
    assign mosi = tx_shift[7];   // MSB first

    // ---------------------------------------------------------------
    // Bus read side
    // ---------------------------------------------------------------
    // TODO: REG_DATA   -> {24'b0, rx_data}
    //       REG_STATUS -> {31'b0, busy}
    //       REG_CS     -> {31'b0, cs_reg}
    //       otherwise  -> 0
    assign mem_rdata = (reg_sel == REG_DATA) ? {24'b0, rx_data} :
                        (reg_sel == REG_STATUS) ? {31'b0, busy} :
                        (reg_sel == REG_CS) ? {31'b0, cs_reg} :
                                               32'b0;

    assign mem_ready = mem_valid;

endmodule
