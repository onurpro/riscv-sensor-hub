#ifndef ADXL362_H
#define ADXL362_H

// Driver for the ADXL362 3-axis accelerometer on the Nexys A7, over the
// SPI HAL. Default configuration after adxl362_init(): +/-2 g range,
// 100 Hz output data rate, so one count = 1 mg.

// Register addresses (ADXL362 datasheet, register map)
#define ADXL362_REG_DEVID_AD   0x00   // reads 0xAD
#define ADXL362_REG_DEVID_MST  0x01   // reads 0x1D
#define ADXL362_REG_PARTID     0x02   // reads 0xF2
#define ADXL362_REG_STATUS     0x0B   // bit0 = DATA_READY
#define ADXL362_REG_XDATA_L    0x0E   // X, Y, Z: 6 bytes, low byte first
#define ADXL362_REG_SOFT_RESET 0x1F   // write 0x52 to reset
#define ADXL362_REG_FILTER_CTL 0x2C   // range and output data rate
#define ADXL362_REG_POWER_CTL  0x2D   // bits[1:0] = 10 -> measurement mode

typedef struct {
    short x, y, z;   // milli-g at the default +/-2 g range
} adxl362_sample;

unsigned char adxl362_read_reg(unsigned char reg);
void adxl362_write_reg(unsigned char reg, unsigned char value);

// Check the ID registers, reset the chip, start measuring.
// Returns 0 on success, -1 if the ID didn't read back as AD 1D F2.
int adxl362_init(void);

// Read X, Y and Z from one sample (single burst, so the axes can't
// come from two different samples).
void adxl362_read_xyz(adxl362_sample *s);

#endif
