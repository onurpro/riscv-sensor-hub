#ifndef I2C_HAL_H
#define I2C_HAL_H

// HAL for the memory-mapped I2C controller (see i2c.v register map).
// Base address 0x50000000:
//   word 0 - CMD (w): [7:0] byte, [8] START, [9] WRITE, [10] READ,
//                     [11] NACK (for READ), [12] STOP
//   word 1 - STATUS (r): bit0 = busy, bit1 = nack (last WRITE not ACKed)
//   word 2 - DATA (r): byte from the last READ
//
// `addr` below is always the 7-bit device address (e.g. 0x4B); the
// read/write bit is added here. Functions returning int give 0 on
// success, -1 if the device didn't acknowledge (absent or refused).

// Register-level helpers: the usual "write the register pointer, then
// read or write data" pattern most I2C sensors use.
int i2c_write_reg(unsigned char addr, unsigned char reg, unsigned char value);
int i2c_read_regs(unsigned char addr, unsigned char reg,
                  unsigned char *buf, int n);

// Raw steps, for devices that don't fit the pattern above.
int  i2c_start_write(unsigned char byte);   // (repeated) START, send byte
int  i2c_write(unsigned char byte);
unsigned char i2c_read(int last);           // last = 1: NACK + STOP
void i2c_stop(void);

#endif
