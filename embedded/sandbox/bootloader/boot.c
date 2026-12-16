#include "inttypes.h"

//defining the variables created in linker file as external arrays , to use in the .c 
extern uint32_t __boot_start__;
extern uint32_t __boot_size__;
extern uint32_t __app_start__;
extern uint32_t __app_size__;

__attribute__((noreturn,naked)) void jump_to_app(uint32_t sp,uint32_t pc){
    __asm("\n\
        msr msp,r0 \n\
        bx r1   \n\
        ");

    //set the main stack pointer to the sp given as a argument
    //content of the pc should be reset handler of the main app

}




int main(void){
    uint32_t *app_adr = (uint32_t *)__app_start__;
    uint32_t app_sp= app_adr[0];
    uint32_t app_pc= app_adr[1];

    *(volatile uint32_t *)0xE000ED08 = (uint32_t)app_adr; 
    jump_to_app(app_sp, app_pc);       //jump to that address

    while(1){}

}
