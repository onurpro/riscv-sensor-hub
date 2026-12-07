#include "gpio_hal.h"

#define LED_REG  (*(volatile unsigned int *)0x10000000)
#define SW_REG   (*(volatile unsigned int *)0x10000004)
#define SSEG_REG (*(volatile unsigned int *)0x10000008)

void gpio_write_leds(unsigned int value) {
    LED_REG = value;
}

unsigned int gpio_read_leds(void) {
    return LED_REG;
}

unsigned int gpio_read_switches(void) {
    return SW_REG;
}

void gpio_write_display(unsigned int value) {
    SSEG_REG = value;
}
