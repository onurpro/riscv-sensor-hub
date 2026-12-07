# Shared firmware build. Each app in apps/<name>/ holds only its own
# sources (usually just main.c); everything in common/ is linked in too.
#
#   make APP=print-test          build apps/print-test
#   make APP=print-test clean    remove its build output
#   make list                    list the apps
#   make compdb                  write compile_commands.json for clangd
#
# Output goes to build/<app>/, and the .coe is also copied to
# build/firmware.coe -- the one path the Vivado blk_mem IP points at.
# Switching apps: make APP=<name>, then regenerate blk_mem in Vivado.
#
# An app can override a common file by having its own copy (e.g. its
# own link.ld or gpio_hal.c): local files win over common/ ones.

APP ?=

PREFIX  ?= riscv64-elf-
CC      = $(PREFIX)gcc
LD      = $(PREFIX)ld
OBJCOPY = $(PREFIX)objcopy
SIZE    = $(PREFIX)size

ROOT    := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
COMMON  := $(ROOT)common
APP_DIR := $(ROOT)apps/$(APP)
OUT     := $(ROOT)build/$(APP)

# -ffunction-sections + --gc-sections: every common/ HAL is compiled for
# every app, but functions the app never calls are dropped at link time.
BASE_CFLAGS = -march=rv32im -mabi=ilp32 -Os -ffreestanding -nostdlib \
              -ffunction-sections -fdata-sections
CFLAGS  = $(BASE_CFLAGS) -I$(APP_DIR) -I$(COMMON)
LDSCRIPT := $(firstword $(wildcard $(APP_DIR)/link.ld) $(COMMON)/link.ld)
LDFLAGS  = -m elf32lriscv -T $(LDSCRIPT) --gc-sections --no-warn-rwx-segments

# App sources, plus common sources the app doesn't override by name.
APP_SRCS    := $(wildcard $(APP_DIR)/*.c $(APP_DIR)/*.S)
APP_NAMES   := $(notdir $(APP_SRCS))
COMMON_SRCS := $(filter-out $(addprefix $(COMMON)/,$(APP_NAMES)), \
                            $(wildcard $(COMMON)/*.c $(COMMON)/*.S))
SRCS := $(APP_SRCS) $(COMMON_SRCS)
OBJS := $(addprefix $(OUT)/,$(addsuffix .o,$(basename $(notdir $(SRCS)))))
HDRS := $(wildcard $(APP_DIR)/*.h $(COMMON)/*.h)

vpath %.c $(APP_DIR) $(COMMON)
vpath %.S $(APP_DIR) $(COMMON)

.PHONY: all clean list check-app compdb
all: check-app $(ROOT)build/firmware.coe
	@$(SIZE) $(OUT)/firmware.elf
	@echo "build/firmware.coe <- $(APP)"

check-app:
	@if [ -z "$(APP)" ]; then echo "Usage: make APP=<name>   (make list to see apps)"; exit 1; fi
	@if [ ! -d "$(APP_DIR)" ]; then echo "No such app: apps/$(APP)"; exit 1; fi

list:
	@ls $(ROOT)apps

compdb:
	@python3 $(ROOT)compdb.py $(CC) $(BASE_CFLAGS)

$(ROOT)build/firmware.coe: $(OUT)/firmware.coe
	cp $< $@

$(OUT)/firmware.coe: $(OUT)/firmware.bin
	python3 $(ROOT)bin2coe.py $< > $@

$(OUT)/firmware.bin: $(OUT)/firmware.elf
	$(OBJCOPY) -O binary $< $@

$(OUT)/firmware.elf: $(OBJS) $(LDSCRIPT)
	$(LD) $(LDFLAGS) -o $@ $(OBJS)

$(OUT)/%.o: %.c $(HDRS) | $(OUT)
	$(CC) $(CFLAGS) -c $< -o $@

$(OUT)/%.o: %.S | $(OUT)
	$(CC) $(CFLAGS) -c $< -o $@

$(OUT):
	mkdir -p $@

clean: check-app
	rm -rf $(OUT)
