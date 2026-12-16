INCLUDE memory_map.ld

SECTIONS {
    .vectors : {KEEP(*(.vectors))} >app
    .text    : {*(.text*)}         >app
    .rodata  : {*(.rodata*)}       >app
}

