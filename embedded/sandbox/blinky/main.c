#include "inttypes.h"
#include "stdbool.h"


struct gpio {
    volatile uint32_t MODER, OTYPER, OSPEEDR, PUPDR, IDR, ODR, BSRR, LCKR, AFR[2];
};

struct rcc {
    volatile uint32_t CR, PLLCFGR, CFGR, CIR, AHB1RSTR, AHB2RSTR, AHB3RSTR, RESERVED0, APB1RSTR, APB2RSTR, RESERVED1[2], AHB1ENR, AHB2ENR, AHB3ENR, RESERVED2, APB1ENR, APB2ENR, RESERVED3[2], AHB1LPENR, AHB2LPENR, AHB3LPENR, RESERVED4, APB1LPENR, APB2LPENR, RESERVED5[2], BDCR, CSR, RESERVED6[2], SSCGR, PLLI2SCFGR, PLLSAICFGR, DCKCFGR;
};

enum {GPIO_MODE_INPUT, GPIO_MODE_OUTPUT, GPIO_MODE_AF, GPIO_MODE_ANALOG};


#define RCC ((struct rcc*)0x40023800)


#define GPIO(bank) ((struct gpio *)(0x40020000 + (0x400*(bank))))
#define PIN(bank,num)(((bank-'A')<<8)|(num))
#define PINBANK(pin) (pin>>8)
#define PINNO(pin) (pin&255)


void gpio_set_mode(uint16_t pin , uint8_t mode){
    
    struct gpio *gpio = GPIO(PINBANK(pin));
    uint8_t n= PINNO(pin);

    gpio->MODER &=~(3u<<(n*2));
    gpio->MODER |= ((mode&3)<<(n*2));
}
void gpio_set_bsrr(uint16_t pin , bool on){
    
    struct gpio *gpio = GPIO(PINBANK(pin));
    uint8_t n= PINNO(pin);
    if (on == true){
        gpio->BSRR = ((1u)<<(n));
    }
    else {
        gpio->BSRR = ((1u)<<(n)<<16);
    }
   


}

//delay fn
void delay (volatile int n){
    for (int i=0;i<n;i++);
}

int main(void){
    RCC->AHB1ENR|=(1u<<1);

    uint16_t pin1=PIN('B',7);
    gpio_set_mode(pin1,GPIO_MODE_OUTPUT);


    while (1){
        uint16_t pin2 = PIN('B',7);
        gpio_set_bsrr(pin2,true);
        delay(50000);

        gpio_set_bsrr(pin2,false);
        delay(50000);

    }

}

// startup code starts here !!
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
