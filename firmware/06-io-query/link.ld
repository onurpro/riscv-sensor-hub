MEMORY {
    MEM (rwx) : ORIGIN = 0x00000000, LENGTH = 512
}
SECTIONS {
    /* _start must sit at the reset address (PROGADDR_RESET = 0), whatever
       order the Makefile hands the object files to the linker in. */
    .text : {
        KEEP(*(.text.start))
        *(.text .text.*)
    } > MEM
}

_stack_top = ORIGIN(MEM) + LENGTH(MEM);
