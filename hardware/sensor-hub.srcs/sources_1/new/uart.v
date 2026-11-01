`timescale 1ns / 1ps

// Memory-mapped UART peripheral: one TX bit-shifter, one RX bit-sampler,
// no FIFO, no interrupts -- software polls STATUS before every access.
// PicoRV32 is built here with ENABLE_IRQ=0 (see picorv32 instantiation
// in top.v), so there is no interrupt line to hook into anyway; a
// polled single-byte register is the natural fit and keeps this module
// a plain two-FSM design instead of a queue with its own edge cases.
//
// Register map (word offset from the UART base address):
//   0x0 (addr[3:2]=00) : TX register, write-only, byte-strobed.
//                         Writing starts a transmission. Ignored while
//                         STATUS.tx_busy is set -- there is no buffer,
//                         so software must poll first (see uart_hal.c).
//   0x4 (addr[3:2]=01) : RX register, read-only. Returns the last
//                         received byte; reading clears STATUS.rx_valid.
//   0x8 (addr[3:2]=10) : STATUS register, read-only.
//                         bit0 = tx_busy, bit1 = rx_valid.
module uart #(
    parameter CLK_FREQ  = 100_000_000,
    parameter BAUD_RATE = 115200
)(
    input         clock,

    input         mem_valid,
    input  [31:0] mem_addr,
    input  [31:0] mem_wdata,
    input  [3:0]  mem_wstrb,
    output [31:0] mem_rdata,
    output        mem_ready,

    output        txd,
    input         rxd
);

    // Clocks per bit, e.g. 100e6 / 115200 = 868 (truncated). The 0.05
    // clock remainder is a ~0.006% baud error -- far inside the ~2%
    // a UART link tolerates -- so integer division is fine here.
    localparam integer BIT_PERIOD  = CLK_FREQ / BAUD_RATE;
    localparam integer HALF_PERIOD = BIT_PERIOD / 2;
    localparam integer CNT_WIDTH   = $clog2(BIT_PERIOD);

    localparam REG_TX     = 2'b00;
    localparam REG_RX     = 2'b01;
    localparam REG_STATUS = 2'b10;

    wire [1:0] reg_sel = mem_addr[3:2];

    // rxd arrives from the PC's UART -- a clock domain with no fixed
    // phase relationship to `clock`. Without resynchronizing it, a
    // transition landing inside a flip-flop's setup/hold window could
    // go metastable and propagate an undefined value into the RX FSM.
    // Two flops give that value one full clock period to settle before
    // the FSM ever reads it.
    reg rxd_meta, rxd_sync;
    always @(posedge clock) begin
        rxd_meta <= rxd;
        rxd_sync <= rxd_meta;
    end

    // =====================================================================
    // Transmit: IDLE -> START(0) -> DATA(8 bits, LSB first) -> STOP(1)
    // =====================================================================
    localparam TX_IDLE = 2'd0, TX_START = 2'd1, TX_DATA = 2'd2, TX_STOP = 2'd3;

    reg [1:0]           tx_state = TX_IDLE;
    reg [CNT_WIDTH-1:0] tx_counter;
    reg [2:0]           tx_bit_idx;
    reg [7:0]           tx_shift;
    reg                 tx_busy = 1'b0;
    reg                 txd_reg = 1'b1;

    wire tx_start = mem_valid && (reg_sel == REG_TX) && mem_wstrb[0] && !tx_busy;

    always @(posedge clock) begin
        case (tx_state)
            TX_IDLE: begin
                txd_reg    <= 1'b1;
                tx_counter <= 0;
                if (tx_start) begin
                    tx_shift <= mem_wdata[7:0];
                    tx_busy  <= 1'b1;
                    tx_state <= TX_START;
                end
            end
            TX_START: begin
                txd_reg <= 1'b0;
                if (tx_counter == BIT_PERIOD - 1) begin
                    tx_counter <= 0;
                    tx_bit_idx <= 0;
                    tx_state   <= TX_DATA;
                end else tx_counter <= tx_counter + 1'b1;
            end
            TX_DATA: begin
                txd_reg <= tx_shift[0]; // LSB first, per RS-232 convention
                if (tx_counter == BIT_PERIOD - 1) begin
                    tx_counter <= 0;
                    tx_shift   <= tx_shift >> 1;
                    if (tx_bit_idx == 3'd7) tx_state <= TX_STOP;
                    else tx_bit_idx <= tx_bit_idx + 1'b1;
                end else tx_counter <= tx_counter + 1'b1;
            end
            TX_STOP: begin
                txd_reg <= 1'b1;
                if (tx_counter == BIT_PERIOD - 1) begin
                    tx_counter <= 0;
                    tx_busy    <= 1'b0;
                    tx_state   <= TX_IDLE;
                end else tx_counter <= tx_counter + 1'b1;
            end
        endcase
    end

    assign txd = txd_reg;

    // =====================================================================
    // Receive: IDLE -> START(sample mid-bit) -> DATA(8 bits) -> STOP
    // =====================================================================
    localparam RX_IDLE = 2'd0, RX_START = 2'd1, RX_DATA = 2'd2, RX_STOP = 2'd3;

    reg [1:0]           rx_state = RX_IDLE;
    reg [CNT_WIDTH-1:0] rx_counter;
    reg [2:0]           rx_bit_idx;
    reg [7:0]           rx_shift;
    reg [7:0]           rx_data;
    reg                 rx_valid = 1'b0;

    wire rx_read = mem_valid && (reg_sel == REG_RX);

    always @(posedge clock) begin
        // Read-to-clear: consuming the byte also clears the "new data"
        // flag. This is placed before the FSM below so that if a fresh
        // byte finishes in the very same cycle as a read, RX_STOP's
        // assignment further down -- later in program order, so it
        // wins -- keeps rx_valid set instead of losing the new byte.
        if (rx_read) rx_valid <= 1'b0;

        case (rx_state)
            RX_IDLE: begin
                rx_counter <= 0;
                if (!rxd_sync) rx_state <= RX_START; // falling edge: possible start bit
            end
            RX_START: begin
                // Wait to the midpoint of the start bit instead of
                // reacting to the edge immediately. This both rejects a
                // single-cycle noise glitch (a real start bit is still
                // low here) and sets up every later sample to land near
                // the middle of its bit, which tolerates small clock
                // drift between the FPGA and the PC.
                if (rx_counter == HALF_PERIOD - 1) begin
                    rx_counter <= 0;
                    if (!rxd_sync) begin
                        rx_bit_idx <= 0;
                        rx_state   <= RX_DATA;
                    end else rx_state <= RX_IDLE; // was a glitch, not a real start bit
                end else rx_counter <= rx_counter + 1'b1;
            end
            RX_DATA: begin
                if (rx_counter == BIT_PERIOD - 1) begin
                    rx_counter <= 0;
                    rx_shift   <= {rxd_sync, rx_shift[7:1]}; // shift right: bit 0 arrived first
                    if (rx_bit_idx == 3'd7) rx_state <= RX_STOP;
                    else rx_bit_idx <= rx_bit_idx + 1'b1;
                end else rx_counter <= rx_counter + 1'b1;
            end
            RX_STOP: begin
                if (rx_counter == BIT_PERIOD - 1) begin
                    rx_data  <= rx_shift;
                    rx_valid <= 1'b1; // overrides the read-clear above; see note
                    rx_state <= RX_IDLE;
                end else rx_counter <= rx_counter + 1'b1;
            end
        endcase
    end

    assign mem_rdata = (reg_sel == REG_RX)     ? {24'b0, rx_data} :
                        (reg_sel == REG_STATUS) ? {30'b0, rx_valid, tx_busy} :
                                                   32'b0;
    assign mem_ready = mem_valid;

endmodule
