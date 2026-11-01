`timescale 1ns / 1ps

// Drives the Nexys A7's 8-digit multiplexed 7-segment display. Each digit
// shares the same segment/dp cathodes; only one digit's anode is active at
// a time, so this continuously scans through all 8 digits fast enough that
// persistence of vision makes them all appear lit (~763Hz full-frame refresh
// at a 100MHz clock -- well above the ~60Hz flicker threshold).
//
// Segments and anodes are active-low (common-anode display).
module sseg_driver(
    input         clock,

    input  [31:0] digits,  // one hex nibble per digit: digit0 = [3:0] -> an[0], ... digit7 = [31:28] -> an[7]

    output [6:0]  seg,     // active-low, bit0=a .. bit6=g
    output        dp,      // active-low; no decimal point support yet, always off
    output [7:0]  an       // active-low, one-hot digit select
    );

    reg [16:0] refresh_counter;
    always @(posedge clock) refresh_counter <= refresh_counter + 1'b1;

    wire [2:0] digit_sel = refresh_counter[16:14];

    assign an = ~(8'b0000_0001 << digit_sel);
    assign dp = 1'b1;

    reg [3:0] nibble;
    always @(*) begin
        case (digit_sel)
            3'd0: nibble = digits[3:0];
            3'd1: nibble = digits[7:4];
            3'd2: nibble = digits[11:8];
            3'd3: nibble = digits[15:12];
            3'd4: nibble = digits[19:16];
            3'd5: nibble = digits[23:20];
            3'd6: nibble = digits[27:24];
            default: nibble = digits[31:28];
        endcase
    end

    // Active-high segment patterns (bit0=a .. bit6=g), inverted below for
    // the active-low display.
    reg [6:0] seg_pattern;
    always @(*) begin
        case (nibble)
            4'h0: seg_pattern = 7'b0111111;
            4'h1: seg_pattern = 7'b0000110;
            4'h2: seg_pattern = 7'b1011011;
            4'h3: seg_pattern = 7'b1001111;
            4'h4: seg_pattern = 7'b1100110;
            4'h5: seg_pattern = 7'b1101101;
            4'h6: seg_pattern = 7'b1111101;
            4'h7: seg_pattern = 7'b0000111;
            4'h8: seg_pattern = 7'b1111111;
            4'h9: seg_pattern = 7'b1101111;
            4'hA: seg_pattern = 7'b1110111;
            4'hB: seg_pattern = 7'b1111100;
            4'hC: seg_pattern = 7'b0111001;
            4'hD: seg_pattern = 7'b1011110;
            4'hE: seg_pattern = 7'b1111001;
            default: seg_pattern = 7'b1110001; // 4'hF
        endcase
    end

    assign seg = ~seg_pattern;

endmodule
