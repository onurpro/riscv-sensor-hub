#ifndef TIMER_HAL_H
#define TIMER_HAL_H

// HAL for the memory-mapped timer peripheral (see timer.v register map).
// Base address 0x30000000: word 0 = COUNT (r/o), microseconds since reset.
// COUNT wraps every ~71.6 minutes; measure intervals as (now - start)
// with unsigned arithmetic and they stay correct across the wrap.

unsigned int timer_now_us(void);
void timer_delay_us(unsigned int us);

#endif
