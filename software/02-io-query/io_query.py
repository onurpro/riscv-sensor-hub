#!/usr/bin/env python3
"""Query the sensor hub's switch/LED state over UART: 's' for switches, 'l' for LEDs.
Pairs with firmware/06-io-query."""
import argparse

import serial


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("query", choices=["s", "l"], help="'s' for switches, 'l' for LEDs")
    parser.add_argument("port", nargs="?", default="/dev/ttyUSB1",
                         help="serial device (default: /dev/ttyUSB1)")
    parser.add_argument("-b", "--baud", type=int, default=115200,
                         help="baud rate (default: 115200, matches uart.v)")
    args = parser.parse_args()

    with serial.Serial(args.port, args.baud, timeout=1) as ser:
        ser.write(args.query.encode("ascii"))
        response = ser.readline().decode("ascii", errors="replace").strip()
        print(response)


if __name__ == "__main__":
    main()
