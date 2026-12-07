#include "print.h"
#include "timer_hal.h"

// print.c bring-up test: prints edge cases once, then a timestamped
// line every second. Compare against the expected values in comments.

static void line(const char *label, void (*fn)(void)) {
    print_str(label);
    fn();
    print_char('\n');
}

static void t_hex(void)  { print_hex32(0xDEADBEEF); }       // DEADBEEF
static void t_hex4(void) { print_hex(0xAB, 4); }            // 00AB
static void t_u0(void)   { print_udec(0); }                 // 0
static void t_umax(void) { print_udec(4294967295u); }       // 4294967295
static void t_u1k(void)  { print_udec(1000); }              // 1000
static void t_neg(void)  { print_dec(-1234); }              // -1234
static void t_min(void)  { print_dec(-2147483647 - 1); }    // -2147483648

void main(void) {
    print_str("print.c test\n");
    line("hex32 DEADBEEF: ", t_hex);
    line("hex4  00AB:     ", t_hex4);
    line("udec  0:        ", t_u0);
    line("udec  max:      ", t_umax);
    line("udec  1000:     ", t_u1k);
    line("dec   -1234:    ", t_neg);
    line("dec   int min:  ", t_min);

    unsigned int next = timer_now_us();
    unsigned int seconds = 0;
    while (1) {
        if ((int)(timer_now_us() - next) >= 0) {
            next += 1000000u;
            print_str("t=");
            print_udec(seconds++);
            print_str("s us=");
            print_udec(timer_now_us());
            print_char('\n');
        }
    }
}
