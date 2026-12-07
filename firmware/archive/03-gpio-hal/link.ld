MEMORY {
    MEM (rwx) : ORIGIN = 0x00000000, LENGTH = 256
}
SECTIONS {
    .text : { *(.text) } > MEM
}

_stack_top = ORIGIN(MEM) + LENGTH(MEM);
