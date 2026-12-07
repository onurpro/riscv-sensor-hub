#include "i2c_hal.h"

#define I2C_CMD    (*(volatile unsigned int *)0x50000000)
#define I2C_STATUS (*(volatile unsigned int *)0x50000004)
#define I2C_DATA   (*(volatile unsigned int *)0x50000008)

#define CMD_START (1u << 8)
#define CMD_WRITE (1u << 9)
#define CMD_READ  (1u << 10)
#define CMD_NACK  (1u << 11)
#define CMD_STOP  (1u << 12)

#define STATUS_BUSY (1u << 0)
#define STATUS_NACK (1u << 1)

// Issue one command and wait for it to finish (write-then-wait, like
// spi_transfer: the caller needs the result).
static unsigned int i2c_cmd(unsigned int cmd) {
    I2C_CMD = cmd;
    unsigned int status;
    while ((status = I2C_STATUS) & STATUS_BUSY);
    return status;
}

int i2c_start_write(unsigned char byte) {
    return (i2c_cmd(CMD_START | CMD_WRITE | byte) & STATUS_NACK) ? -1 : 0;
}

int i2c_write(unsigned char byte) {
    return (i2c_cmd(CMD_WRITE | byte) & STATUS_NACK) ? -1 : 0;
}

unsigned char i2c_read(int last) {
    i2c_cmd(last ? (CMD_READ | CMD_NACK | CMD_STOP) : CMD_READ);
    return (unsigned char)I2C_DATA;
}

void i2c_stop(void) {
    i2c_cmd(CMD_STOP);
}

int i2c_write_reg(unsigned char addr, unsigned char reg, unsigned char value) {
    if (i2c_start_write(addr << 1) || i2c_write(reg) || i2c_write(value)) {
        i2c_stop();   // always release the bus, even after a NACK
        return -1;
    }
    i2c_stop();
    return 0;
}

int i2c_read_regs(unsigned char addr, unsigned char reg,
                  unsigned char *buf, int n) {
    // Set the register pointer, then a repeated START (no STOP in
    // between) switches to reading without releasing the bus.
    if (i2c_start_write(addr << 1) || i2c_write(reg) ||
        i2c_start_write((addr << 1) | 1)) {
        i2c_stop();
        return -1;
    }
    for (int i = 0; i < n; i++)
        buf[i] = i2c_read(i == n - 1);   // ACK all but the last; last ends with STOP
    return 0;
}
