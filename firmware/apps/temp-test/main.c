#include "adt7420.h"
#include "i2c_hal.h"
#include "print.h"
#include "timer_hal.h"

// I2C bring-up: read the ADT7420's ID once, then the temperature once a
// second. A working link prints "ID CB" then lines like "T 31.25 C".
// Expect a few degrees above room temperature: the FPGA warms the board.

void main(void) {
    unsigned char id;
    print_str("ADT7420 ID: ");
    if (i2c_read_regs(ADT7420_ADDR, ADT7420_REG_ID, &id, 1) != 0) {
        print_str("no ACK (sensor not answering)\n");
        while (1);
    }
    print_hex(id, 2);
    print_str(id == 0xCB ? " (ok)\n" : " (expected CB)\n");

    while (1) {
        int t;
        if (adt7420_read_centi_c(&t) == 0) {
            print_str("T ");
            print_fixed(t, 2);
            print_str(" C\n");
        } else {
            print_str("E,i2c read failed\n");
        }
        timer_delay_us(1000000);
    }
}
