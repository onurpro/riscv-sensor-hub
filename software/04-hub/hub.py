#!/usr/bin/env python3
"""Talk to the sensor-hub firmware (firmware/apps/hub).

  hub.py info              print the board's info line
  hub.py read              one sample, both sensors
  hub.py stream            stream at 10 Hz until Ctrl+C (then sends 'p')
  hub.py stream --csv log.csv   ...and save the samples

Sample lines from the board: S,<ms>,<x_mg>,<y_mg>,<z_mg>,<temp_centi_C>
(empty fields for a sensor that isn't present)."""
import argparse
import csv
import math

import serial


def parse_sample(line):
    """'S,1200,-12,8,1004,2875' -> dict, or None if it isn't a sample line.
    Empty fields (missing sensor) become None."""
    fields = line.split(",")
    if len(fields) != 6 or fields[0] != "S":
        return None
    try:
        vals = [int(f) if f else None for f in fields[1:]]
    except ValueError:
        return None
    ms, x, y, z, t = vals
    return {"ms": ms, "x": x, "y": y, "z": z, "t": t}


def fmt(s):
    out = f"{s['ms']:9d} ms"
    if s["x"] is not None:
        mag = math.sqrt(s["x"] ** 2 + s["y"] ** 2 + s["z"] ** 2) / 1000
        out += (f"   accel x {s['x'] / 1000:6.3f}  y {s['y'] / 1000:6.3f}"
                f"  z {s['z'] / 1000:6.3f} g  |a| {mag:5.3f} g")
    else:
        out += "   accel   --"
    out += f"   temp {s['t'] / 100:6.2f} C" if s["t"] is not None else "   temp   --"
    return out


def lines(ser):
    """Yield decoded lines; print '#' info and 'E,' error lines as they come."""
    while True:
        raw = ser.readline()
        if not raw:
            yield None  # timeout
            continue
        line = raw.decode("ascii", errors="replace").strip()
        if line.startswith("#"):
            print(line)
        elif line.startswith("E,"):
            print("board error:", line[2:])
        elif line:
            yield line


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=["info", "read", "stream"])
    parser.add_argument("port", nargs="?", default="/dev/ttyUSB1",
                        help="serial device (default: /dev/ttyUSB1)")
    parser.add_argument("-b", "--baud", type=int, default=115200)
    parser.add_argument("--csv", metavar="FILE", help="stream: also write samples to CSV")
    args = parser.parse_args()

    with serial.Serial(args.port, args.baud, timeout=1) as ser:
        ser.reset_input_buffer()
        ser.write(b"p")  # known state: not streaming (harmless if it wasn't)
        ser.reset_input_buffer()

        if args.command == "info":
            ser.write(b"?")
            # lines() prints the '#' reply itself; the next readline then
            # times out (yields None) and we're done.
            for line in lines(ser):
                if line is None:
                    break
            return

        if args.command == "read":
            ser.write(b"r")
            for line in lines(ser):
                if line is None:
                    print("(no reply -- is the hub firmware loaded and CPU_RESETN pressed?)")
                    return
                s = parse_sample(line)
                if s:
                    print(fmt(s))
                    return

        # stream
        out_file = open(args.csv, "w", newline="") if args.csv else None
        out = csv.writer(out_file) if out_file else None
        if out:
            out.writerow(["ms", "x_mg", "y_mg", "z_mg", "temp_centi_C"])
        ser.write(b"s")
        try:
            for line in lines(ser):
                if line is None:
                    print("(no data -- is the hub firmware loaded and CPU_RESETN pressed?)")
                    continue
                s = parse_sample(line)
                if not s:
                    print("skipping malformed line:", repr(line))
                    continue
                print(fmt(s))
                if out:
                    out.writerow([s["ms"], s["x"], s["y"], s["z"], s["t"]])
        except KeyboardInterrupt:
            pass
        finally:
            ser.write(b"p")
            if out_file:
                out_file.close()


if __name__ == "__main__":
    main()
