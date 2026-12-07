#ifndef ADT7420_H
#define ADT7420_H

// Driver for the ADT7420 temperature sensor on the Nexys A7, over the
// I2C HAL. Default configuration: continuous conversion, 13-bit,
// 0.0625 C (1/16 degree) per count, a new reading every ~240 ms.

#define ADT7420_ADDR        0x4B   // A0 = A1 = 1 on the Nexys A7

#define ADT7420_REG_TEMP_MSB 0x00
#define ADT7420_REG_TEMP_LSB 0x01
#define ADT7420_REG_STATUS   0x02
#define ADT7420_REG_CONFIG   0x03
#define ADT7420_REG_ID       0x0B  // reads 0xCB

// Check the ID register. 0 on success, -1 if the sensor didn't answer
// or the ID is wrong.
int adt7420_init(void);

// Latest temperature in hundredths of a degree C (2506 = 25.06 C).
// Returns 0 on success, -1 on an I2C error (*centi_c left unchanged).
int adt7420_read_centi_c(int *centi_c);

#endif
