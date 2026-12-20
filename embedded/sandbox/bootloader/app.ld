INCLUDE memory_map.ld

ENTRY(_reset);

_estack = ORIGIN(sram) + LENGTH(sram);

SECTIONS {
  .vectors : { KEEP(*(.vectors)) } > app
  .text    : { *(.text*) }         > app
  .rodata  : { *(.rodata*) }       > app

  .data : {
    _sdata = .;
    *(.first_data)
    *(.data SORT(.data.*))
    _edata = .;
  } > sram AT > app
  _sidata = LOADADDR(.data);

  .bss : {
    _sbss = .;
    *(.bss SORT(.bss.*) COMMON)
    _ebss = .;
  } > sram

  . = ALIGN(8);
  _end = .;
}