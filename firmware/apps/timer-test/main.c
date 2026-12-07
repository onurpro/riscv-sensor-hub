#include "gpio_hal.h"
#include "timer_hal.h"
#include "uart_hal.h"

// Timer bring-up test:
//  - LED0 toggles every 500 ms (visible check that the timer ticks at 1 MHz)
//  - once a second, the current COUNT is sent over UART as hex. Successive
//    lines should differ by about 0x000F4240 (1,000,000 us).

#define LED_PERIOD_US    500000u
#define REPORT_PERIOD_US 1000000u

static void print_hex32(unsigned int v) {
    for (int shift = 28; shift >= 0; shift -= 4) {
        unsigned int nibble = (v >> shift) & 0xF;
        uart_putc(nibble < 10 ? '0' + nibble : 'A' + nibble - 10);
    }
    uart_putc('\n');
}

void main(void) {
    unsigned int leds = 0;
    unsigned int next_led    = timer_now_us();
    unsigned int next_report = next_led;

    while (1) {
        unsigned int now = timer_now_us();

        // (int)(now - deadline) >= 0 means "deadline reached", wrap-safe.
        // Adding the period to the deadline (not to now) keeps the
        // schedule from drifting when an iteration runs late.
        if ((int)(now - next_led) >= 0) {
            next_led += LED_PERIOD_US;
            leds ^= 1;
            gpio_write_leds(leds);
        }
        if ((int)(now - next_report) >= 0) {
            next_report += REPORT_PERIOD_US;
            print_hex32(now);
        }
    }
}
