#include "timer_hal.h"

#define TIMER_COUNT (*(volatile unsigned int *)0x30000000)

unsigned int timer_now_us(void) {
    return TIMER_COUNT;
}

void timer_delay_us(unsigned int us) {
    unsigned int start = TIMER_COUNT;
    while (TIMER_COUNT - start < us);
}
