#ifndef GPIO_HAL_H
#define GPIO_HAL_H

// HAL for the memory-mapped GPIO peripheral (see gpio.v register map).
// Base address 0x10000000:
//   word 0 - LED output register, read/write
//   word 1 - switch input register, read-only
//   word 2 - 7-seg display register, write-only (8 x 4-bit hex nibbles,
//            digit0 = bits[3:0] .. digit7 = bits[31:28])

void gpio_write_leds(unsigned int value);
unsigned int gpio_read_leds(void);
unsigned int gpio_read_switches(void);
void gpio_write_display(unsigned int value);

#endif
