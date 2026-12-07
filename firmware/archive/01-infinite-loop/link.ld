MEMORY {
    MEM (rx) : ORIGIN = 0x00000000, LENGTH = 64
}
SECTIONS {
    .text : { *(.text) } > MEM
}
