#ifndef SPI_HAL_H
#define SPI_HAL_H

// HAL for the memory-mapped SPI controller (see spi.v register map).
// Base address 0x40000000:
//   word 0 - DATA:   write starts an 8-bit transfer; read = last byte received
//   word 1 - STATUS: bit0 = busy (read-only)
//   word 2 - CS:     bit0 = level on cs_n (1 = deselected, the reset value)
//
// Mode 0, MSB first, 1 MHz. Every transfer sends and receives one byte
// at the same time. CS is under software control so a multi-byte
// transaction (command, address, data...) stays selected throughout.

void spi_select(void);                     // CS low: start a transaction
void spi_deselect(void);                   // CS high: end it
unsigned char spi_transfer(unsigned char tx);  // send tx, return the byte received

#endif
