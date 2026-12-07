MEMORY {
    MEM (rwx) : ORIGIN = 0x00000000, LENGTH = 8k
}
SECTIONS {
    /* _start must sit at the reset address (PROGADDR_RESET = 0), whatever
       order the Makefile hands the object files to the linker in. */
    .text : {
        KEEP(*(.text.start))
        *(.text .text.*)
    } > MEM

    /* Constants: string literals, const tables. */
    .rodata : { *(.rodata .rodata.* .srodata .srodata.*) } > MEM

    /* Initialised globals. The whole image is loaded straight into BRAM,
       which is writable, so these are used in place: no copy needed. */
    .data : { *(.data .data.* .sdata .sdata.*) } > MEM

    /* Zero-initialised globals. Not stored in the image; start.S clears
       this range, since unused BRAM is filled with 0x13 (nop), not 0. */
    .bss (NOLOAD) : {
        . = ALIGN(4);
        _bss_start = .;
        *(.bss .bss.* .sbss .sbss.* COMMON)
        . = ALIGN(4);
        _bss_end = .;
    } > MEM
}

_stack_top = ORIGIN(MEM) + LENGTH(MEM);
