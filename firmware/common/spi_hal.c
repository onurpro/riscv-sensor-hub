#include "spi_hal.h"

#define SPI_DATA   (*(volatile unsigned int *)0x40000000)
#define SPI_STATUS (*(volatile unsigned int *)0x40000004)
#define SPI_CS     (*(volatile unsigned int *)0x40000008)

#define SPI_STATUS_BUSY (1 << 0)

void spi_select(void) {
    // drive cs_n low (write 0 to the CS register)
    SPI_CS = 0;
}

void spi_deselect(void) {
    // drive cs_n high (write 1 to the CS register)
    SPI_CS = 1;
}

unsigned char spi_transfer(unsigned char tx) {
    SPI_DATA = tx;
    while (SPI_STATUS & SPI_STATUS_BUSY);
    return (unsigned char)SPI_DATA;
}
