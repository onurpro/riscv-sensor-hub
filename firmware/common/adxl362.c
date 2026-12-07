#include "adxl362.h"
#include "spi_hal.h"
#include "timer_hal.h"

#define CMD_WRITE_REG 0x0A
#define CMD_READ_REG  0x0B

unsigned char adxl362_read_reg(unsigned char reg) {
    spi_select();
    spi_transfer(CMD_READ_REG);
    spi_transfer(reg);
    unsigned char value = spi_transfer(0x00);   // dummy out, value in
    spi_deselect();
    return value;
}

void adxl362_write_reg(unsigned char reg, unsigned char value) {
    spi_select();
    spi_transfer(CMD_WRITE_REG);
    spi_transfer(reg);
    spi_transfer(value);
    spi_deselect();
}

int adxl362_init(void) {
    if (adxl362_read_reg(ADXL362_REG_DEVID_AD)  != 0xAD ||
        adxl362_read_reg(ADXL362_REG_DEVID_MST) != 0x1D ||
        adxl362_read_reg(ADXL362_REG_PARTID)    != 0xF2)
        return -1;

    // Start from a known state regardless of what ran before a CPU
    // reset (the sensor keeps its settings; only the FPGA was reset).
    adxl362_write_reg(ADXL362_REG_SOFT_RESET, 0x52);
    timer_delay_us(1000);   // datasheet: wait 0.5 ms after a soft reset

    // FILTER_CTL keeps its reset value: +/-2 g, 100 Hz.
    adxl362_write_reg(ADXL362_REG_POWER_CTL, 0x02);   // measurement mode

    // Settling: ~4/ODR (40 ms at 100 Hz) before the first sample is valid.
    timer_delay_us(50000);
    return 0;
}

void adxl362_read_xyz(adxl362_sample *s) {
    unsigned char b[6];

    // One transaction: the address auto-increments after each byte, and
    // the chip holds the output registers steady for the whole burst.
    spi_select();
    spi_transfer(CMD_READ_REG);
    spi_transfer(ADXL362_REG_XDATA_L);
    for (int i = 0; i < 6; i++)
        b[i] = spi_transfer(0x00);
    spi_deselect();

    // Each axis is 12-bit two's complement, low byte first. The chip
    // fills the top 4 bits of the high byte with copies of the sign bit,
    // so the 16-bit pair is already a correct signed value: -1 mg reads
    // as 0xFF 0xFF, not 0x0F 0xFF. Casting to short keeps that sign.
    s->x = (short)(b[0] | (b[1] << 8));
    s->y = (short)(b[2] | (b[3] << 8));
    s->z = (short)(b[4] | (b[5] << 8));
}
