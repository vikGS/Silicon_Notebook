INCLUDE memory_map.ld

ENTRY(_reset);

_estack = ORIGIN(sram) + LENGTH(sram);

SECTIONS {
  .vectors : { KEEP(*(.vectors)) } > boot
  .text    : { *(.text*) }         > boot
  .rodata  : { *(.rodata*) }       > boot

  .data : {
    _sdata = .;
    *(.first_data)
    *(.data SORT(.data.*))
    _edata = .;
  } > sram AT > boot
  _sidata = LOADADDR(.data);

  .bss : {
    _sbss = .;
    *(.bss SORT(.bss.*) COMMON)
    _ebss = .;
  } > sram

  . = ALIGN(8);
  _end = .;
}
