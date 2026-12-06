#ifndef PRINT_H
#define PRINT_H

// Text formatting over UART, built on uart_putc(). Nothing here touches
// hardware directly. None of these append a newline; print '\n' yourself.
//
// No function here divides: RV32I has no DIV instruction and this build
// does not link libgcc, so decimal conversion subtracts powers of ten.

void print_char(char c);
void print_str(const char *s);

// Hex, uppercase, zero-padded to `digits` nibbles (1..8), no "0x" prefix.
void print_hex(unsigned int value, int digits);
void print_hex32(unsigned int value);   // 8 digits

// Decimal, no padding.
void print_udec(unsigned int value);    // 0 .. 4294967295
void print_dec(int value);              // -2147483648 .. 2147483647

#endif
