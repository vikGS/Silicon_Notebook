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

    uart_init();