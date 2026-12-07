#ifndef UART_HAL_H
#define UART_HAL_H

// HAL for the memory-mapped UART peripheral (see uart.v register map).
// Base address 0x20000000: word 0 = TX (w/o), word 1 = RX (r/o),
// word 2 = STATUS (r/o, bit0 = tx_busy, bit1 = rx_valid).

void uart_putc(char c);
char uart_getc(void);         // blocks until a byte arrives
int  uart_rx_ready(void);      // 1 if a byte is waiting (uart_getc won't block)

#endif
