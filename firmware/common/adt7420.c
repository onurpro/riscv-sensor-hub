#include "adt7420.h"
#include "i2c_hal.h"

int adt7420_init(void) {
    unsigned char id;
    if (i2c_read_regs(ADT7420_ADDR, ADT7420_REG_ID, &id, 1) != 0)
        return -1;
    return id == 0xCB ? 0 : -1;
    // CONFIG keeps its power-on default (continuous, 13-bit). The first
    // conversion after power-up takes ~240 ms; after a CPU reset the
    // sensor has been running all along, so there's nothing to wait for.
}

int adt7420_read_centi_c(int *centi_c) {
    unsigned char b[2];
    if (i2c_read_regs(ADT7420_ADDR, ADT7420_REG_TEMP_MSB, b, 2) != 0)
        return -1;

    // MSB first (unlike the ADXL362). In 13-bit mode the temperature is
    // in bits [15:3], two's complement; bits [2:0] are status flags.
    // Shifting the signed 16-bit value right by 3 keeps the sign
    // (arithmetic shift) and drops the flags: result in 1/16 C.
    short raw = (short)((b[0] << 8) | b[1]);
    int sixteenths = raw >> 3;

    // 1/16 C -> 1/100 C: x * 100 / 16 = x * 25 / 4. Truncates toward
    // zero; the sensor's 0.0625 C step is finer than we print anyway.
    *centi_c = sixteenths * 25 / 4;
    return 0;
}
