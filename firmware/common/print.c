#include "print.h"
#include "uart_hal.h"

void print_char(char c) {
    uart_putc(c);
}

void print_str(const char *s) {
    while (*s) uart_putc(*s++);
}

void print_hex(unsigned int value, int digits) {
    for (int shift = (digits - 1) * 4; shift >= 0; shift -= 4) {
        unsigned int nibble = (value >> shift) & 0xF;
        uart_putc(nibble < 10 ? '0' + nibble : 'A' + nibble - 10);
    }
}

void print_hex32(unsigned int value) {
    print_hex(value, 8);
}

void print_udec(unsigned int value) {
    char buf[10];            // 4294967295 has 10 digits
    int n = 0;
    do {
        buf[n++] = '0' + value % 10;   // lowest digit first
        value /= 10;
    } while (value);
    while (n) uart_putc(buf[--n]);     // print them in reverse
}

void print_dec(int value) {
    if (value < 0) {
        uart_putc('-');
        // Negate in unsigned arithmetic: -(-2147483648) overflows an int,
        // but 0u - 0x80000000u is 0x80000000u, which is the right magnitude.
        print_udec(0u - (unsigned int)value);
    } else {
        print_udec((unsigned int)value);
    }
}

void print_fixed(int value, int decimals) {
    // Work on the magnitude in unsigned, as print_dec does, so that
    // INT_MIN doesn't overflow when negated.
    unsigned int mag = value < 0 ? 0u - (unsigned int)value : (unsigned int)value;
    unsigned int scale = 1;
    for (int i = 0; i < decimals; i++) scale *= 10;

    if (value < 0) uart_putc('-');
    print_udec(mag / scale);              // whole part ("-0.05": prints 0)
    if (decimals == 0) return;
    uart_putc('.');

    // Fractional part, zero-padded to `decimals` digits: 5 -> "05".
    unsigned int frac = mag % scale;
    for (unsigned int p = scale / 10; p > 0; p /= 10) {
        uart_putc('0' + frac / p);
        frac %= p;
    }
}
