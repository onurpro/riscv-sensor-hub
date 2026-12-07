# RISC-V Sensor Hub

A sensor hub built from the ground up on an FPGA: a RISC-V soft-core CPU,
custom memory-mapped peripherals written in Verilog, bare-metal C
firmware, and Python tools on the host. It reads the board's
accelerometer (over SPI) and temperature sensor (over I2C) and streams
the data to a PC over UART.

**Board:** Digilent Nexys A7-100T (Xilinx Artix-7) &nbsp;·&nbsp;
**CPU:** PicoRV32 (RV32IM) at 100 MHz &nbsp;·&nbsp;
**Tools:** Vivado, RISC-V GCC, Python

```
$ python software/04-hub/hub.py stream
     1200 ms   accel x -0.012  y  0.008  z  1.004 g  |a| 1.004 g   temp  28.75 C
     1300 ms   accel x -0.011  y  0.009  z  1.002 g  |a| 1.002 g   temp  28.75 C
```

## Highlights

- **Full stack, hardware to host:** the system is designed across RTL,
  bus architecture, drivers, application firmware and a PC client.
- **Custom peripherals in Verilog:** UART, SPI controller, I2C
  controller (open-drain, repeated start, clock stretching), a
  microsecond timer, GPIO and a 7-segment display driver.
- **Verified before hardware:** the SPI and I2C controllers were tested
  in simulation (Vivado xsim) against behavioural models of the real
  sensors, including an I2C target that stretches the clock.
- **Bare-metal firmware with a layered design:** a startup routine and
  linker script, register-level HALs, device drivers (ADXL362, ADT7420),
  then applications, all sharing one set of sources.
- **Timing closed at 100 MHz** (worst negative slack +2.4 ns) using
  under 3% of the FPGA's logic.

## Architecture

```mermaid
flowchart LR
    CPU["PicoRV32<br/>RV32IM, 100 MHz"] -->|native memory bus| BUS["Address decoder<br/>(mem_bus.v)"]
    BUS --> BRAM["8 KiB BRAM<br/>code + data + stack"]
    BUS --> GPIO["GPIO<br/>LEDs, switches, 7-seg"]
    BUS --> UART["UART<br/>115200 8N1"]
    BUS --> TIMER["Timer<br/>1 µs ticks"]
    BUS --> SPI["SPI controller<br/>mode 0, 1 MHz"]
    BUS --> I2C["I2C controller<br/>100 kHz"]
    UART <-->|USB-UART| PC["Host PC<br/>Python tools"]
    SPI <--> ACC["ADXL362<br/>accelerometer"]
    I2C <--> TMP["ADT7420<br/>temperature"]
```

The CPU talks to every peripheral through one memory-mapped bus. The
top 4 address bits select the device, and each peripheral decodes its
own registers:

| Address | Device | Registers |
|---|---|---|
| `0x0000_0000` | BRAM (8 KiB) | program, data, stack |
| `0x1000_0000` | GPIO | LEDs, switches, 7-segment |
| `0x2000_0000` | UART | TX, RX, status |
| `0x3000_0000` | Timer | microsecond counter |
| `0x4000_0000` | SPI | data, status, chip select |
| `0x5000_0000` | I2C | command, status, data |

Each Verilog module documents its register map in its header comment.

## Repository layout

```
hardware/                 Vivado project
  sensor-hub.srcs/sources_1/new/
    top.v                 top level: CPU, bus, peripherals, pins
    mem_bus.v             address decoder
    cpu_bram_bridge.v     CPU bus to block RAM
    uart.v  spi.v  i2c.v  timer.v  gpio.v  sseg_driver.v
    picorv32.v            CPU core (third party, unmodified)

firmware/
  common/                 start.S, link.ld, HALs, drivers, print
  apps/                   one folder per program (main.c only)
    hub/                  both sensors + command protocol
    accel-stream/  temp-test/  spi-devid/  timer-test/  print-test/  io-query/
  archive/                early bring-up milestones, kept for reference
  Makefile                make APP=<name>

software/                 Python host tools
  04-hub/hub.py           info / read / stream (+ CSV logging)
  03-accel-stream/  02-io-query/  01-uart-console/
```

## Hub protocol

Single-character commands over UART at 115200 baud:

| Send | Response |
|---|---|
| `r` | one sample |
| `s` | stream a sample every 100 ms |
| `p` | stop streaming |
| `?` | info line, including which sensors were detected |

Sample line: `S,<ms>,<x_mg>,<y_mg>,<z_mg>,<temp_centi_C>`, with
acceleration in milli-g and temperature in hundredths of a degree
Celsius. A sensor that isn't detected leaves its fields empty instead of
stopping the hub.

## Building and running

**Requirements:** Vivado (tested with 2025.2), `riscv64-elf-gcc`
(builds for `rv32im`), Python 3 with `pyserial`.

```bash
# 1. Firmware: writes firmware/build/firmware.coe, which the BRAM loads
cd firmware
make APP=hub

# 2. Hardware: open hardware/sensor-hub.xpr in Vivado, regenerate the
#    blk_mem IP (it initialises from firmware/build/firmware.coe),
#    generate the bitstream and program the board.
#    Press CPU_RESETN after programming to start the CPU.

# 3. Host
cd ..
python -m venv .venv && .venv/bin/pip install -r software/requirements.txt
.venv/bin/python software/04-hub/hub.py stream
```

`make list` shows the available apps; `make compdb` writes a
`compile_commands.json` for clangd.

## Interesting problems along the way

- **The CPU started in the middle of the program.** The reset vector is
  address 0, but the linker placed object files in alphabetical order,
  so a HAL function landed at address 0. Its `ret` jumped back to 0 in a
  silent loop: no trap and no output, just a UART that never answered.
  The fix was to give the startup code its own section and pin it first
  in the linker script, so it no longer depends on build order.
- **An undeclared wire disconnected the accelerometer.** A case mismatch
  between port names (`acl_miso` and `ACL_MISO`) made Verilog quietly
  create new, unconnected nets, and every SPI read returned `0x00`. New
  modules now use `` `default_nettype none ``, which turns this into a
  compile error.
- **Zero-initialised globals weren't zero.** Unused BRAM is filled with
  `0x13` (a RISC-V no-op), not 0, so the startup code now clears `.bss`
  explicitly before `main`.

## Status and next steps

Working on hardware: both sensors, the command protocol and streaming.

Planned:
- Power-on reset, so the CPU starts without pressing the reset button
- Interrupts (PicoRV32 IRQs) for UART receive and a periodic timer tick
- Sampling paced by the accelerometer's data-ready interrupt
- Live plotting on the host

## How this was built

I used this project to learn the fundamentals of digital design and
embedded systems, and also to learn how to work with an AI coding
agent (Claude Code) as part of an engineering workflow.

* Written by me: the transfer logic of the SPI and I2C controllers
(clock edges, open-drain signalling, acknowledge bits), the SPI HAL
and ADXL362 register access, the bus and top-level integration, and
the early peripherals and Vivado setup.
* Written with the agent, reviewed by me: module skeletons and
specs, the build system, the Python tools, and the simulation testbenches.
* Workflow: for the parts I wanted to learn, the agent wrote a
spec and skeleton, I implemented the logic, and it reviewed my
changes and checked them in simulation before I tested on hardware.

Using the agent for supporting code let me spend my time on the parts
I wanted to understand in depth: bus protocols, timing, and how the
CPU actually starts running code.