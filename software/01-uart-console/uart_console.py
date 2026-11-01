#!/usr/bin/env python3
"""Interactive console for the sensor hub's UART: type + Enter to send, incoming
bytes print live in the background. Self-contained, so nothing else should have
the serial port open at the same time (only one process can read it)."""
import argparse
import sys
import threading

import serial


def reader_loop(ser):
    while True:
        data = ser.read(ser.in_waiting or 1)
        if data:
            sys.stdout.write(data.decode("ascii", errors="replace"))
            sys.stdout.flush()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("port", nargs="?", default="/dev/ttyUSB0",
                         help="serial device (default: /dev/ttyUSB0)")
    parser.add_argument("-b", "--baud", type=int, default=115200,
                         help="baud rate (default: 115200, matches uart.v)")
    args = parser.parse_args()

    with serial.Serial(args.port, args.baud, timeout=0.1) as ser:
        print(f"Connected to {args.port} @ {args.baud} baud. "
              "Type + Enter to send, Ctrl-C to quit.", file=sys.stderr)
        threading.Thread(target=reader_loop, args=(ser,), daemon=True).start()
        try:
            while True:
                line = input()
                ser.write(line.encode("ascii"))
        except (KeyboardInterrupt, EOFError):
            pass


if __name__ == "__main__":
    main()
