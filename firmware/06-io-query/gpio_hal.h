#ifndef GPIO_HAL_H
#define GPIO_HAL_H

// HAL for the memory-mapped GPIO peripheral (see gpio.v register map).
// Base address 0x10000000: word 0 = LED output (r/w), word 1 = switch input (r/o).

void gpio_write_leds(unsigned int value);
unsigned int gpio_read_leds(void);
unsigned int gpio_read_switches(void);

#endif
