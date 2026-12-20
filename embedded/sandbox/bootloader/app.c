#include "inttypes.h"
extern void _estack (void);

uint16_t a=5;
uint16_t b=0;

int main (void){
    return 0;
}

__attribute__((noreturn,naked)) void _reset(void){
    extern long _sbss,_ebss,_edata,_sdata,_sidata;
    for (long *dst = &_sbss;dst<&_ebss;dst++) *dst=0;
    for (long *dst = &_sdata,*src=&_sidata;dst<&_edata;) *dst++=*src++;

    main();
    while(1){}
}

__attribute__((section(".vectors"))) void (*const tab[16+91])(void)= {
    _estack,_reset
};