#include "adxl362.h"
#include "gpio_hal.h"
#include "print.h"
#include "timer_hal.h"

// Streams accelerometer readings over UART, one line every 100 ms:
//
//   S,<ms>,<x>,<y>,<z>
//
// ms = milliseconds since reset; x, y, z in milli-g. Board flat on the
// desk: roughly x=0, y=0, z=1000 (gravity). software/03-accel-stream
// reads and parses this.
//
// LED0 toggles with every sample as a visible heartbeat. On a sensor
// ID mismatch, prints "E,adxl362 not found" once a second instead.

#define PERIOD_US 100000u   // 10 Hz output (sensor samples at 100 Hz)

void main(void) {
    if (adxl362_init() != 0) {
        while (1) {
            print_str("E,adxl362 not found\n");
            timer_delay_us(1000000);
        }
    }

    print_str("# accel-stream: S,ms,x_mg,y_mg,z_mg\n");

    unsigned int next = timer_now_us();
    unsigned int ms = 0;
    unsigned int leds = 0;

    while (1) {
        if ((int)(timer_now_us() - next) >= 0) {
            next += PERIOD_US;

            adxl362_sample s;
            adxl362_read_xyz(&s);

            print_str("S,");
            print_udec(ms);
            print_char(',');
            print_dec(s.x);
            print_char(',');
            print_dec(s.y);
            print_char(',');
            print_dec(s.z);
            print_char('\n');

            ms += PERIOD_US / 1000;
            leds ^= 1;
            gpio_write_leds(leds);
        }
    }
}
