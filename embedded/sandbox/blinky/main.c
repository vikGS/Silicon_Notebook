#include "inttypes.h"
#include "stdbool.h"

int main(void);

__attribute__((noreturn,naked)) void _reset (void){
    extern long _sbss,_ebss,_sdata,_edata,_sidata;
    for(long *dst=&_sbss;dst<&_ebss;dst++) *dst=0;
    for(long *dst=&_sdata,*src=&_sidata;dst<&_edata;) *dst++=*src++;

    main();
    for(;;) (void)0;

}


extern void _estack (void);// defined in linker 

__attribute__((section(".vectors"))) void (*const tab[16+91])(void)={
    _estack,_reset
};


struct gpio {
    volatile uint32_t MODER, OTYPER, OSPEEDR, PUPDR, IDR, ODR, BSRR, LCKR, AFR[2];
};

#define GPIOB ((struct gpio*)0x40020400)
#define RCC_AHB1ENR ((volatile uint32_t*)(0x40023800+ 0x30))

void delay (volatile int n){
    
    for (int i=0;i<n;i++);


}

int main(void){
    *RCC_AHB1ENR|=0x02;

    GPIOB -> MODER &= ~(3u<<14);
    GPIOB -> MODER |= (1u<<14);

    while (1){
        GPIOB -> BSRR =(1u<<7);
        delay(50000);

        GPIOB -> BSRR=(1u<<7<<16);
        delay(50000);

    }

}
