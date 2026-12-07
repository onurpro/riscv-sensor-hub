.section .text.start, "ax"   # link.ld places this first, at the reset address
.global _start
_start:
    la sp, _stack_top   # C code needs a valid stack pointer before it runs

    # C assumes zero-initialised globals start at 0. Unused BRAM holds
    # 0x13 (the .coe fill value), so clear .bss by hand.
    la t0, _bss_start
    la t1, _bss_end
clear_bss:
    bgeu t0, t1, bss_done
    sw zero, 0(t0)
    addi t0, t0, 4
    j clear_bss
bss_done:
    jal main

hang:
    j hang              # main() never returns, but trap here just in case
