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
