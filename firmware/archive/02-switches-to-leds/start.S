.section .text
.global _start
_start:
    la sp, _stack_top   # C code needs a valid stack pointer before it runs
    jal main

hang:
    j hang              # main() never returns, but trap here just in case
