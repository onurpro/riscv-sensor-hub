#include "uart_hal.h"

void main(void){
    while(1){
        char c = uart_getc();
        uart_putc(c);
    }
}
