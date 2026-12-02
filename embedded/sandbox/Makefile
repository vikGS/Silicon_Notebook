firmware.bin : firmware.elf
	arm-none-eabi-objcopy -O binary firmware.elf firmware.bin

firmware.elf : main.o link.ld
	arm-none-eabi-gcc -T link.ld -nostdlib main.o -o firmware.elf

main.o : main.c
	arm-none-eabi-gcc -mcpu=cortex-m4 -c main.c





	