.section .text
.global _start
_start:
    j _start        # infinite loop — CPU stays alive, trap LED stays off
