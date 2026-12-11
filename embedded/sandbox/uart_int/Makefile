SIM_SCRIPT := run.resc

.PHONY: sim

firmware.bin: firmware.elf
	arm-none-eabi-objcopy -O binary firmware.elf firmware.bin

firmware.elf: main.o link.ld
	arm-none-eabi-gcc -mcpu=cortex-m4 -mthumb -T link.ld -nostdlib main.o -o firmware.elf

main.o: main.c
	arm-none-eabi-gcc -mcpu=cortex-m4 -mthumb -Os -c main.c

sim: firmware.elf $(SIM_SCRIPT)
	-ulimit -c 0; renode --console run.resc; stty sane