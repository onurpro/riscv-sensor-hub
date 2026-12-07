#include "gpio_hal.h"

void main(void){
    while(1){
        unsigned int all_switches = gpio_read_switches();

        unsigned int num1 = all_switches & 0xFF;
        unsigned int num2 = (all_switches & 0xFF00) >> 8;

        gpio_write_leds(num1 + num2);
        gpio_write_display(num1 + num2);

    }
}
