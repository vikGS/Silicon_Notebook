
#include "inttypes.h"
#include "stdbool.h"


struct gpio {
    volatile uint32_t MODER, OTYPER, OSPEEDR, PUPDR, IDR, ODR, BSRR, LCKR, AFR[2];
};

struct rcc {
    volatile uint32_t CR, PLLCFGR, CFGR, CIR, AHB1RSTR, AHB2RSTR, AHB3RSTR, RESERVED0, APB1RSTR, APB2RSTR, RESERVED1[2], AHB1ENR, AHB2ENR, AHB3ENR, RESERVED2, APB1ENR, APB2ENR, RESERVED3[2], AHB1LPENR, AHB2LPENR, AHB3LPENR, RESERVED4, APB1LPENR, APB2LPENR, RESERVED5[2], BDCR, CSR, RESERVED6[2], SSCGR, PLLI2SCFGR, PLLSAICFGR, DCKCFGR;
};

struct systick {
    volatile uint32_t CTRL,LOAD,VAL,CALIB;
};

struct uart {
    volatile uint32_t SR, DR, BRR, CR1;
};

enum {GPIO_MODE_INPUT, GPIO_MODE_OUTPUT, GPIO_MODE_AF, GPIO_MODE_ANALOG};


#define RCC ((struct rcc*)0x40023800)
#define SYSTICK ((struct systick*)0xE000E010)
#define GPIO(bank) ((struct gpio *)(0x40020000 + (0x400*(bank))))
#define PIN(bank,num)(((bank-'A')<<8)|(num))
#define PINBANK(pin) (pin>>8)
#define PINNO(pin) (pin&255)
#define UART ((struct uart*)0x40011000)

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

void systick_init(void){
    
    SYSTICK->LOAD=15999;
    SYSTICK->VAL=0;
    SYSTICK->CTRL=(1u<<0)|(1u<<1)|(1u<<2);

}

volatile uint32_t sticks;
void systick_handler (void){
    sticks++;
}

//delay using systick 
bool glance (uint32_t *t,uint32_t prd){
    uint32_t now=sticks;
    if (now-*t >=prd ){
        *t+=prd;
        return true;
    }
    else 
        return false ;
}

void uart_init(void){
    RCC->APB2ENR|=0x10;
    RCC->AHB1ENR|=0x01;
    uint16_t pin3=PIN('A',9);
    gpio_set_mode(pin3, GPIO_MODE_AF);
    uint16_t pin4=PIN('A',10);
    gpio_set_mode(pin4, GPIO_MODE_AF);
    GPIO(0)->AFR[1]&=~(0xFF0u);
    GPIO(0)->AFR[1]|=0x770;
    UART->BRR=139;
    UART->CR1=(1u<<13)|(1u<<3)|(1u<<2);
}


char UARTRX (void){
    while((UART->SR&0x20)==0);
    char c = UART->DR;
    return c;

}


void UARTTX (char c){
    while((UART->SR&0x80)==0);
    UART->DR=c;
}

int main(void){

    RCC->AHB1ENR|=(1u<<1);

    uint16_t pin1=PIN('B',7);
    gpio_set_mode(pin1,GPIO_MODE_OUTPUT);

    uint16_t pin2 = PIN('B',7);
    systick_init();

    uart_init();
    char c;

    while (1){
        c= UARTRX();
        if (c=='o'){
            gpio_set_bsrr(pin2,true);
            const char *str = "Led is On\r\n";
            while(*str){
                UARTTX(*str++);
            }
        }
        if (c=='h'){
            gpio_set_bsrr(pin2,false);
            const char *str = "Led is Off\r\n";
            while(*str){
                UARTTX(*str++);
            }
        }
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
    _estack,_reset,0,0,0,0,0,0,0,0,0,0,0,0,0,systick_handler
};
