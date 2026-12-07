#include "adt7420.h"
#include "adxl362.h"
#include "gpio_hal.h"
#include "print.h"
#include "timer_hal.h"
#include "uart_hal.h"

// Sensor hub: both on-board sensors behind a one-character command
// protocol over UART.
//
//   PC sends   board does
//   r          send one sample line now
//   s          start streaming, one sample line every 100 ms
//   p          stop streaming
//   ?          send the info line
//
// Sample line:  S,<ms>,<x_mg>,<y_mg>,<z_mg>,<temp_centi_C>
//   ms           milliseconds since reset (wraps after ~71 minutes)
//   x/y/z_mg     acceleration in milli-g (ADXL362, +/-2 g)
//   temp_centi_C temperature in hundredths of a degree C (ADT7420)
// A sensor that failed to initialise leaves its fields empty, e.g.
// "S,1200,,,,2875" with no accelerometer.
//
// Other lines: "# ..." info, "E,..." errors. Newlines and carriage
// returns from the PC are ignored, so typing in a terminal works too.
//
// Nothing here waits on the UART: commands are checked with
// uart_rx_ready() each time round the loop, so streaming keeps its
// schedule while commands arrive.

#define PERIOD_US 100000u

static int accel_ok, temp_ok;

static void send_info(void) {
    print_str("# sensor-hub: S,ms,x_mg,y_mg,z_mg,temp_centi_C"
              " | r=read s=stream p=stop ?=info | accel=");
    print_str(accel_ok ? "ok" : "missing");
    print_str(" temp=");
    print_str(temp_ok ? "ok" : "missing");
    print_char('\n');
}

static void send_sample(void) {
    print_str("S,");
    print_udec(timer_now_us() / 1000);

    if (accel_ok) {
        adxl362_sample s;
        adxl362_read_xyz(&s);
        print_char(','); print_dec(s.x);
        print_char(','); print_dec(s.y);
        print_char(','); print_dec(s.z);
    } else {
        print_str(",,,");
    }

    print_char(',');
    int t;
    if (temp_ok && adt7420_read_centi_c(&t) == 0)
        print_dec(t);
    print_char('\n');
}

void main(void) {
    accel_ok = (adxl362_init() == 0);
    temp_ok  = (adt7420_init() == 0);
    if (!accel_ok) print_str("E,adxl362 not found\n");
    if (!temp_ok)  print_str("E,adt7420 not found\n");
    send_info();

    int streaming = 0;
    unsigned int next = 0;
    unsigned int leds = 0;

    while (1) {
        if (uart_rx_ready()) {
            char c = uart_getc();   // won't block: a byte is waiting
            switch (c) {
            case 'r': send_sample(); break;
            case 's': streaming = 1; next = timer_now_us(); break;
            case 'p': streaming = 0; break;
            case '?': send_info(); break;
            case '\r': case '\n': break;
            default:
                print_str("E,unknown command ");
                print_char(c);
                print_char('\n');
            }
        }

        if (streaming && (int)(timer_now_us() - next) >= 0) {
            next += PERIOD_US;
            send_sample();
            leds ^= 1;
            gpio_write_leds(leds);   // LED0 blinks while streaming
        }
    }
}
