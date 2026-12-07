#include "uart_hal.h"

#define UART_TX     (*(volatile unsigned int *)0x20000000)
#define UART_RX     (*(volatile unsigned int *)0x20000004)
#define UART_STATUS (*(volatile unsigned int *)0x20000008)

#define UART_STATUS_TX_BUSY  (1 << 0)
#define UART_STATUS_RX_VALID (1 << 1)

void uart_putc(char c) {
    while (UART_STATUS & UART_STATUS_TX_BUSY);
    UART_TX = (unsigned char)c;
}

char uart_getc(void) {
    while (!(UART_STATUS & UART_STATUS_RX_VALID));
    return (char)UART_RX;
}

int uart_rx_ready(void) {
    return (UART_STATUS & UART_STATUS_RX_VALID) != 0;
}
