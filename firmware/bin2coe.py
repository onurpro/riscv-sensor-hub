#!/usr/bin/env python3
"""Convert a flat binary to a Xilinx .coe init file (32-bit words, hex radix)."""
import sys

data = open(sys.argv[1], 'rb').read()
# pad to multiple of 4 bytes
if len(data) % 4:
    data += b'\x00' * (4 - len(data) % 4)

words = [int.from_bytes(data[i:i+4], 'little') for i in range(0, len(data), 4)]

print("memory_initialization_radix=16;")
print("memory_initialization_vector=")
print(',\n'.join(f'{w:08x}' for w in words) + ';')
