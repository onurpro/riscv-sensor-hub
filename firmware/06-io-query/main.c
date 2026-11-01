#include "gpio_hal.h"
#include "uart_hal.h"

static void send_binary16(unsigned int value) {
    unsigned int mask = 0x8000;
    while (mask) {
        uart_putc((value & mask) ? '1' : '0');
        mask >>= 1;
    }
    uart_putc('\n');
}

void main(void){
    while(1){
        char cmd = uart_getc();
        if (cmd == 's') send_binary16(gpio_read_switches());
        else if (cmd == 'l') send_binary16(gpio_read_leds());
    }
}
