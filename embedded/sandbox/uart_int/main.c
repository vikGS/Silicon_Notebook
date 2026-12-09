#include "inttypes.h"
#include "stdbool.h"


struct gpio {
    volatile uint32_t MODER, OTYPER, OSPEEDR, PUPDR, IDR, ODR, BSRR, LCKR, AFR[2];
};

struct rcc {
    volatile uint32_t CR, PLLCFGR, CFGR, CIR, AHB1RSTR, AHB2RSTR, AHB3RSTR, RESERVED0, APB1RSTR, APB2RSTR, RESERVED1[2], AHB1ENR, AHB2ENR, AHB3ENR, RESERVED2, APB1ENR, APB2ENR, RESERVED3[2], AHB1LPENR, AHB2LPENR, AHB3LPENR, RESERVED4, APB1LPENR, APB2LPENR, RESERVED5[2], BDCR, CSR, RESERVED6[2], SSCGR, PLLI2SCFGR, PLLSAICFGR, DCKCFGR;
};

struct uart {
    volatile uint32_t SR, DR, BRR, CR1;
};

struct nvic {
    volatile uint32_t ISER[7],ICER[7],ISPR[7],ICPR[7],IABR[7],IPR[59],STIR;
};

enum {GPIO_MODE_INPUT, GPIO_MODE_OUTPUT, GPIO_MODE_AF, GPIO_MODE_ANALOG};
volatile bool on = false ;

#define RCC ((struct rcc*)0x40023800)
#define GPIO(bank) ((struct gpio *)(0x40020000 + (0x400*(bank))))
#define PIN(bank,num)(((bank-'A')<<8)|(num))
#define PINBANK(pin) (pin>>8)
#define PINNO(pin) (pin&255)
#define UART ((struct uart*)0x40011000)
#define NVIC ((struct nvic*)0xE000E100)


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
    UART->CR1=(1u<<13)|(1u<<3)|(1u<<2)|(1u<<5);
}


char UARTRX (void){
    char c='\0';
    if((UART->SR&0x20)!=0){
        c = UART->DR;
    }
    return c;
}

void usart1_handler (void){

    char s = UARTRX();
    on=!on;

}

void nvic_enable_irq(uint32_t n){
    NVIC->ISER[1]|=(1u<<(n&31));
}

int main(void){

    RCC->AHB1ENR|=(1u<<1);

    uint16_t pin1=PIN('B',7);
    gpio_set_mode(pin1,GPIO_MODE_OUTPUT);

    uart_init();
    nvic_enable_irq(37);


    while (1){
        if (on){
            gpio_set_bsrr(pin1,true);
        }
        else {
            gpio_set_bsrr(pin1,false); 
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
    [0]=_estack, [1]=_reset, [53]=usart1_handler
};