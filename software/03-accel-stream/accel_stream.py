#!/usr/bin/env python3
"""Read the accel-stream firmware's output and show it live.
Pairs with firmware/apps/accel-stream.

Each line from the board is  S,<ms>,<x_mg>,<y_mg>,<z_mg>.
Prints one row per sample with values in g, the total magnitude
(~1.00 g at rest, whatever the orientation), and a bar for each axis.
--csv writes the raw samples to a file as well."""
import argparse
import csv
import math

import serial

BAR_WIDTH = 20  # characters for 0..+1 g (and the same again for 0..-1 g)


def bar(mg):
    """'....|####' style bar: left of the | is negative, right is positive."""
    n = min(BAR_WIDTH, round(abs(mg) / 1000 * BAR_WIDTH))
    neg = ("#" * n if mg < 0 else "").rjust(BAR_WIDTH, ".")
    pos = ("#" * n if mg > 0 else "").ljust(BAR_WIDTH, ".")
    return f"{neg}|{pos}"


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("port", nargs="?", default="/dev/ttyUSB1",
                        help="serial device (default: /dev/ttyUSB1)")
    parser.add_argument("-b", "--baud", type=int, default=115200,
                        help="baud rate (default: 115200, matches uart.v)")
    parser.add_argument("--csv", metavar="FILE", help="also write samples to a CSV file")
    args = parser.parse_args()

    out = None
    if args.csv:
        out_file = open(args.csv, "w", newline="")
        out = csv.writer(out_file)
        out.writerow(["ms", "x_mg", "y_mg", "z_mg"])

    with serial.Serial(args.port, args.baud, timeout=2) as ser:
        ser.reset_input_buffer()  # drop any partial line from before we opened
        print(f"{'ms':>8} {'x g':>6} {'y g':>6} {'z g':>6} {'|a| g':>6}")
        try:
            while True:
                line = ser.readline().decode("ascii", errors="replace").strip()
                if not line:
                    print("(no data -- is accel-stream loaded and CPU_RESETN pressed?)")
                    continue
                if line.startswith("#"):
                    continue  # firmware banner/comment
                if line.startswith("E,"):
                    print("board error:", line[2:])
                    continue

                fields = line.split(",")
                if len(fields) != 5 or fields[0] != "S":
                    print("skipping malformed line:", repr(line))
                    continue
                try:
                    ms, x, y, z = (int(f) for f in fields[1:])
                except ValueError:
                    print("skipping malformed line:", repr(line))
                    continue

                mag = math.sqrt(x * x + y * y + z * z) / 1000
                print(f"{ms:8d} {x/1000:6.2f} {y/1000:6.2f} {z/1000:6.2f} {mag:6.2f}"
                      f"  X {bar(x)}  Y {bar(y)}  Z {bar(z)}")
                if out:
                    out.writerow([ms, x, y, z])
        except KeyboardInterrupt:
            pass
        finally:
            if out:
                out_file.close()


if __name__ == "__main__":
    main()
