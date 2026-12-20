MEMORY
{
    boot(rx) : ORIGIN = 0x08000000 , LENGTH = 32K
    app (rx) : ORIGIN = 0x08008000 , LENGTH = 480K
    sram(rwx)  : ORIGIN = 0x20000000, LENGTH = 128k
}

__boot_start__ = ORIGIN(boot);
__boot_size__ = LENGTH(boot);
__app_start__ = ORIGIN(app);
__app_size__ = LENGTH(app);

