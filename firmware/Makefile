# Shared build for every firmware/NN-name directory. Run from inside one:
#   cd 04-sseg-hal && make -f ../Makefile
#   cd 04-sseg-hal && make -f ../Makefile clean
# Builds the .c/.S files and link.ld in the current directory into
# firmware.elf, firmware.bin and firmware.coe.

PREFIX ?= riscv64-elf-
CC      = $(PREFIX)gcc
LD      = $(PREFIX)ld
OBJCOPY = $(PREFIX)objcopy
SIZE    = $(PREFIX)size

CFLAGS  = -march=rv32im -mabi=ilp32 -Os -ffreestanding -nostdlib
LDFLAGS = -m elf32lriscv -T link.ld

SRCS := $(wildcard *.c) $(wildcard *.S)
OBJS := $(addsuffix .o,$(basename $(SRCS)))

.PHONY: all clean
all: firmware.coe
	@$(SIZE) firmware.elf

firmware.coe: firmware.bin
	python3 $(dir $(lastword $(MAKEFILE_LIST)))bin2coe.py $< > $@

firmware.bin: firmware.elf
	$(OBJCOPY) -O binary $< $@

firmware.elf: $(OBJS) link.ld
	$(LD) $(LDFLAGS) -o $@ $(OBJS)

%.o: %.c $(wildcard *.h)
	$(CC) $(CFLAGS) -c $< -o $@

%.o: %.S
	$(CC) $(CFLAGS) -c $< -o $@

clean:
	rm -f *.o firmware.elf firmware.bin firmware.coe
