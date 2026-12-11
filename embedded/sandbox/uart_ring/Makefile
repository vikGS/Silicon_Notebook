CC   = arm-none-eabi-gcc
GDB ?= arm-none-eabi-gdb
CFLAGS = -mcpu=cortex-m4 -mthumb -Og -g -Wall -Wextra

firmware.elf: main.c link.ld
	$(CC) $(CFLAGS) -c main.c
	$(CC) $(CFLAGS) -T link.ld -nostdlib main.o -o firmware.elf

sim: firmware.elf
	-ulimit -c 0; renode --console run.resc; stty sane

gdb: firmware.elf
	$(GDB) -q firmware.elf -ex "target remote :3333"

clean:
	rm -f main.o firmware.elf

.PHONY: sim gdb clean