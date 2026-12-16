INCLUDE memory_map.ld

SECTIONS {
    .vectors : {KEEP(*(.vectors))} >boot
    .text    : {*(.text*)}         >boot
    .rodata  : {*(.rodata*)}       >boot
}

