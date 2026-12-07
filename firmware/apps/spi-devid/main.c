#include "print.h"
#include "spi_hal.h"

// SPI bring-up: read the ADXL362's three fixed ID registers and print
// them. A working link prints "AD 1D F2".

#define ADXL362_CMD_WRITE_REG 0x0A
#define ADXL362_CMD_READ_REG  0x0B

#define ADXL362_DEVID_AD   0x00   // expect 0xAD
#define ADXL362_DEVID_MST  0x01   // expect 0x1D
#define ADXL362_PARTID     0x02   // expect 0xF2

static unsigned char adxl362_read_reg(unsigned char reg) {
    // TODO: one transaction, CS held low for all three bytes:
    //   select
    //   send the read command
    //   send the register address
    //   send a dummy byte (0x00) -- the register's value comes back here
    //   deselect
    // Return the value from the third transfer.
    spi_select();
    spi_transfer(ADXL362_CMD_READ_REG);
    spi_transfer(reg);
    unsigned char value = spi_transfer(0x00);
    spi_deselect();
    return value;
}

void main(void) {
    print_str("ADXL362 ID: ");
    print_hex(adxl362_read_reg(ADXL362_DEVID_AD), 2);
    print_char(' ');
    print_hex(adxl362_read_reg(ADXL362_DEVID_MST), 2);
    print_char(' ');
    print_hex(adxl362_read_reg(ADXL362_PARTID), 2);
    print_char('\n');

    while (1);
}
