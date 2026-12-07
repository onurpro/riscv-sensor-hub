`timescale 1ns / 1ps
`default_nettype none

// Memory-mapped I2C controller (master), 100 kHz, with clock stretching.
// Byte-level: firmware issues one command at a time (START + WRITE a
// byte, READ a byte + STOP, ...) and polls STATUS.busy, like spi.v.
//
// Register map (word offset from the I2C base address, 0x50000000):
//   0x0 (addr[3:2]=00) : CMD, write-only. Ignored while busy. Bits:
//                          [7:0] byte to send (for WRITE)
//                          [8]   START  - (repeated) start condition first
//                          [9]   WRITE  - send [7:0], read the slave's ACK
//                          [10]  READ   - receive a byte, then send ACK/NACK
//                          [11]  NACK   - for READ: answer NACK (last byte)
//                                         instead of ACK
//                          [12]  STOP   - stop condition last
//                        Stages run in order START -> WRITE/READ -> STOP;
//                        any of them may be omitted. Set WRITE or READ,
//                        not both.
//   0x4 (addr[3:2]=01) : STATUS, read-only.
//                          bit0 = busy
//                          bit1 = nack: the slave did NOT acknowledge the
//                                 last WRITE (wrong address, or it refused)
//   0x8 (addr[3:2]=10) : DATA, read-only. Byte received by the last READ.
//
// ---------------------------------------------------------------------
// Open drain: nobody ever drives SCL or SDA high. To send a 1 you
// *release* the line and the board's pull-up resistor brings it high;
// to send a 0 you pull it low. That's what lets the slave pull SDA low
// to ACK, and pull SCL low to make you wait (clock stretching).
// In this module: scl_low / sda_low = 1 means "pull low", 0 means
// "release". Read what's actually on the wire from scl_in / sda_in.
//
// ---------------------------------------------------------------------
// Timing: every stage is made of 4-phase steps, each phase a quarter of
// the 10 us bit period (QUARTER = 250 system clocks). Your logic acts
// on the tick that ENDS a phase. Phase 2 cannot end until SCL actually
// reads high (that wait is clock stretching; already handled below).
//
//            end of ph0      end of ph1     end of ph2         end of ph3
//   START :  release SDA     release SCL    pull SDA low       pull SCL low
//   BIT   :  set SDA *       release SCL    sample SDA **      pull SCL low
//   STOP  :  pull SDA low    release SCL    release SDA        (nothing)
//
//   A WRITE or READ stage is 9 BIT steps: bit_idx 0..7 = data (MSB
//   first), bit_idx 8 = acknowledge.
//
//   * set SDA, by stage and bit:
//       WRITE, data bits : sda_low = inverse of the bit being sent
//       WRITE, ack bit   : release (the slave answers)
//       READ,  data bits : release (the slave sends)
//       READ,  ack bit   : pull low to ACK, release to NACK (send_nack)
//   ** sample SDA, by stage and bit:
//       WRITE, ack bit   : nack_err <= sda_in  (low = ACK = good)
//       READ,  data bits : shift sda_in into rx_shift
//       others           : nothing
//
//   The I2C rule all of this follows: SDA only changes while SCL is low.
//   SDA changing while SCL is high is what *means* START (falling) or
//   STOP (rising) -- which is exactly what those two rows do.
module i2c #(
    parameter CLK_FREQ = 100_000_000,
    parameter I2C_FREQ = 100_000
)(
    input  wire        clock,
    input  wire        resetn,

    input  wire        mem_valid,
    input  wire [31:0] mem_addr,
    input  wire [31:0] mem_wdata,
    input  wire [3:0]  mem_wstrb,
    output wire [31:0] mem_rdata,
    output wire        mem_ready,

    inout  wire        scl,
    inout  wire        sda
);

    localparam integer QUARTER = CLK_FREQ / I2C_FREQ / 4;   // 250
    localparam integer CNT_W   = $clog2(QUARTER);

    localparam REG_CMD    = 2'b00;
    localparam REG_STATUS = 2'b01;
    localparam REG_DATA   = 2'b10;

    wire [1:0] reg_sel = mem_addr[3:2];

    // -------------------------------------------------------------
    // Open-drain pins
    // -------------------------------------------------------------
    reg scl_low = 1'b0;
    reg sda_low = 1'b0;

    assign scl = scl_low ? 1'b0 : 1'bz;
    assign sda = sda_low ? 1'b0 : 1'bz;

    // The lines are driven by other chips and rise slowly through the
    // pull-up: synchronise before using them, as uart.v does for rxd.
    reg scl_meta = 1'b1, scl_in = 1'b1;
    reg sda_meta = 1'b1, sda_in = 1'b1;
    always @(posedge clock) begin
        scl_meta <= scl;  scl_in <= scl_meta;
        sda_meta <= sda;  sda_in <= sda_meta;
    end

    // -------------------------------------------------------------
    // Command / sequencing state
    // -------------------------------------------------------------
    localparam S_IDLE  = 3'd0,
               S_START = 3'd1,
               S_WRITE = 3'd2,
               S_READ  = 3'd3,
               S_STOP  = 3'd4;

    reg [2:0]       state = S_IDLE;
    reg [1:0]       phase;
    reg [CNT_W-1:0] counter;
    reg [3:0]       bit_idx;      // 0..7 data, 8 = ack

    reg             do_write, do_read, do_stop, send_nack;
    reg [7:0]       tx_shift;     // bit 7 is the next bit to send
    reg [7:0]       rx_shift;
    reg [7:0]       rx_data;
    reg             nack_err = 1'b0;

    wire busy = (state != S_IDLE);
    wire cmd  = mem_valid && (reg_sel == REG_CMD) && (mem_wstrb != 4'b0) && !busy;

    wire tick    = (counter == QUARTER - 1);
    wire stretch = (phase == 2'd2) && !scl_in;   // slave is holding SCL low

    always @(posedge clock) begin
        if (!resetn) begin
            state    <= S_IDLE;
            scl_low  <= 1'b0;
            sda_low  <= 1'b0;
            nack_err <= 1'b0;
        end else if (state == S_IDLE) begin
            counter <= 0;
            phase   <= 0;
            if (cmd) begin
                tx_shift  <= mem_wdata[7:0];
                do_write  <= mem_wdata[9];
                do_read   <= mem_wdata[10] && !mem_wdata[9];
                send_nack <= mem_wdata[11];
                do_stop   <= mem_wdata[12];
                bit_idx   <= 0;
                if (mem_wdata[9]) nack_err <= 1'b0;

                state <= mem_wdata[8]  ? S_START :
                         mem_wdata[9]  ? S_WRITE :
                         mem_wdata[10] ? S_READ  :
                         mem_wdata[12] ? S_STOP  : S_IDLE;
            end
        end else if (!tick) begin
            counter <= counter + 1'b1;
        end else if (stretch) begin
            // Hold here (counter stays at QUARTER-1, so this re-checks
            // every clock) until the slave lets SCL go high.
        end else begin
            counter <= 0;
            phase   <= phase + 1'b1;   // 3 wraps to 0

            case (state)
                S_START: begin
                    case (phase)
                        2'd0: sda_low <= 1'b0;
                        2'd1: scl_low <= 1'b0;
                        2'd2: sda_low <= 1'b1;
                        2'd3: scl_low <= 1'b1;
                    endcase
                end

                S_WRITE: begin
                    case (phase)
                        2'd0: if (bit_idx == 4'd8) sda_low <= 1'b0; else sda_low <= ~tx_shift[7];
                        2'd1: scl_low <= 1'b0;
                        2'd2: if (bit_idx == 4'd8) nack_err <= sda_in;
                        2'd3: begin
                                scl_low <= 1'b1;
                                if (bit_idx != 4'd8) tx_shift <= tx_shift << 1;
                              end
                    endcase
                end

                S_READ: begin
                    case (phase)
                        2'd0: if (bit_idx == 4'd8) sda_low <= ~send_nack; else sda_low <= 1'b0;
                        2'd1: scl_low <= 1'b0;
                        2'd2: if (bit_idx != 4'd8) rx_shift <= {rx_shift[6:0], sda_in};
                        2'd3: begin
                                scl_low <= 1'b1;
                                if (bit_idx == 4'd8) rx_data <= rx_shift;
                              end
                    endcase
                end

                S_STOP: begin
                    case (phase)
                        2'd0: sda_low <= 1'b1;
                        2'd1: scl_low <= 1'b0;
                        2'd2: sda_low <= 1'b0;
                        2'd3: ;
                    endcase
                end

                default: ;
            endcase

            // End of a step: move to the next bit, or to the next stage.
            if (phase == 2'd3) begin
                case (state)
                    S_START:
                        state <= do_write ? S_WRITE :
                                 do_read  ? S_READ  :
                                 do_stop  ? S_STOP  : S_IDLE;
                    S_WRITE, S_READ:
                        if (bit_idx == 4'd8)
                            state <= do_stop ? S_STOP : S_IDLE;
                        else
                            bit_idx <= bit_idx + 1'b1;
                    S_STOP:
                        state <= S_IDLE;
                    default: ;
                endcase
            end
        end
    end

    assign mem_rdata = (reg_sel == REG_STATUS) ? {30'b0, nack_err, busy} :
                       (reg_sel == REG_DATA)   ? {24'b0, rx_data}        :
                                                 32'b0;
    assign mem_ready = mem_valid;

endmodule

`default_nettype wire
