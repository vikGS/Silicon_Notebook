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

struct systick {
    volatile uint32_t CTRL,LOAD,VAL,CALIB;
};


struct flash
{
    volatile uint32_t ACR,KEYR,OPTKEYR,SR,CR,OPTCR;
};



enum {GPIO_MODE_INPUT, GPIO_MODE_OUTPUT, GPIO_MODE_AF, GPIO_MODE_ANALOG};

//ring buffer
#define SIZE 16u  // power of 2 !!
#define MASK (SIZE-1u)
volatile uint8_t buf[SIZE];
volatile uint32_t head=0,tail=0,overflow=0;



#define RCC ((struct rcc*)0x40023800)
#define GPIO(bank) ((struct gpio *)(0x40020000 + (0x400*(bank))))
#define PIN(bank,num)(((bank-'A')<<8)|(num))
#define PINBANK(pin) (pin>>8)
#define PINNO(pin) (pin&255)
#define UART2 ((struct uart*)0x40004400)
#define NVIC ((struct nvic*)0xE000E100)
#define SYSTICK ((struct systick*)0xE000E010)
#define FLASH ((struct flash*)0x40023C00)


void gpio_set_mode(uint16_t pin , uint8_t mode){
    
    struct gpio *gpio = GPIO(PINBANK(pin));
    uint8_t n= PINNO(pin);

    gpio->MODER &=~(3u<<(n*2));
    gpio->MODER |= ((mode&3)<<(n*2));
}
void gpio_set_bsrr(uint16_t pin , bool state){
    
    struct gpio *gpio = GPIO(PINBANK(pin));
    uint8_t n= PINNO(pin);
    if (state == true){
        gpio->BSRR = ((1u)<<(n));
    }
    else {
        gpio->BSRR = ((1u)<<(n)<<16);
    }
}

void systick_init(void){
    
    SYSTICK->VAL=0;
    SYSTICK->CTRL=(1u<<0)|(1u<<1)|(1u<<2);

}

volatile uint32_t sticks;
void systick_handler (void){
    sticks++;
}

bool glance (uint32_t *t,uint32_t prd){
    uint32_t now=sticks;
    if (now-*t >=prd ){
        *t+=prd;
        return true;
    }
    else 
        return false ;
}

void nvic_enable_irq(uint32_t n){
    NVIC->ISER[n >> 5] = 1u << (n & 31);
}

void uart_init(void){
    RCC->APB1ENR|=(1u<<17);
    RCC->AHB1ENR|=0x01;
    uint16_t pin3=PIN('A',2);
    gpio_set_mode(pin3, GPIO_MODE_AF);
    uint16_t pin4=PIN('A',3);

    gpio_set_mode(pin4, GPIO_MODE_AF);
    GPIO(0)->AFR[0]&=~(0xFF00u);
    GPIO(0)->AFR[0]|=0x7700;
    UART2->BRR=365;
    UART2->CR1=(1u<<13)|(1u<<3)|(1u<<2)|(1u<<5);
}

void UARTTX(char c ){
    while((UART2->SR&0x80)==0);
    UART2->DR=c;
}

void uart_puts(const char *msg){
    while (*msg!='\0'){
        UARTTX(*msg);
        msg++;
    }
}

void usart2_handler (void){
    uint32_t sr = UART2->SR;
    if((sr&0x28)!=0){   // rxne or ore
        uint8_t s = UART2->DR;  // read always, else storm

        if((head-tail)!=SIZE){
            buf[head&MASK]=s;
            head++;   // store first then head++
        }
        else{
            overflow++;
        }
    }
}

bool uart_read(uint8_t *c){
    if(head==tail) return false;
    *c = buf[tail&MASK];
    tail++;
    return true;
}

void clock_init(void){
    RCC->CR|=(1u<<18);  //hse bypass
    RCC->CR |= 1u<<16;  //hseon
    while ((RCC->CR&(1u<<17))==0);   //polling hserdy
    RCC->APB1ENR |= 1u<<28;    //enable clock for pwr
    RCC->PLLCFGR = 0x27412A04;  // configuring PLL 

    FLASH->ACR |= 0x702;   //2 wait states + caches
    while ((FLASH->ACR&(0xF))!=2);  
    RCC->CFGR |= 0x1000;  //set prescalers
    RCC->CR|=(1u<<24);   //enable PLLON
    while ((RCC->CR&(1u<<25))==0);   //polling PLLRDY
    RCC->CFGR&=~0x3;  //clearing src 
    RCC->CFGR|=0x2;  //setting src to pll
    while ((RCC->CFGR & (3u<<2)) != (2u<<2));  //polling SWS

    SYSTICK->LOAD=83999;

}

int main(void){
    clock_init();
    RCC->AHB1ENR|=0x01;
    uint16_t pin1 = PIN('A',5);
    gpio_set_mode(pin1,GPIO_MODE_OUTPUT);

    uart_init();
    nvic_enable_irq(38);

    uart_puts("ready\r\n");

    uint32_t last_ov = 0;
    uint8_t c;

    systick_init();
    uint32_t note=0;
    bool on=true;
    uint32_t prd=500;

    while (1){
        if (uart_read(&c)){
            UARTTX(c);   // echo here not in isr
        }

        if (overflow != last_ov){
            last_ov = overflow;
            uart_puts("Full\r\n");
        }

        if (glance(&note,prd)){
            gpio_set_bsrr(pin1,on);
            on=!on;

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
    [0]=_estack, [1]=_reset, [15]=systick_handler, [54]=usart2_handler
};