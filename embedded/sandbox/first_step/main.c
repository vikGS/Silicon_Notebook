int main(void){
    return 0;
}
__attribute__((noreturn,naked)) void _reset (void){
    extern long _sbss,_ebss,_sdata,_edata,_sidata;
    for(long *dst=&_sbss;dst<&_ebss;dst++) *dst=0;
    for(long *dst=&_sdata,*src=&_sidata;dst<&_edata;) *dst++=*src++;

    main();
    for(;;) (void)0;

}
//noreturn : the function wont return
//naked :tells the compiler not save epilogue and prologue

extern void _estack (void);// defined in linker 

__attribute__((section(".vectors"))) void (*const tab[16+91])(void)={
    _estack,_reset
};

//the above attribute tells the compiler to place the tab variable in .vectors which will be specified in linker script where to be places like flash mem.
//we are placing only the first two values in the tab out of (16+91)
