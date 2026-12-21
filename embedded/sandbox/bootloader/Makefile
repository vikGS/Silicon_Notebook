.PHONY: all clean sim 

SIM_SCRIPT:= run.resc

all: boot.elf app.bin 

app.bin: app.elf
	arm-none-eabi-objcopy -O binary app.elf app.bin

app.elf: app.o app.ld memory_map.ld
	arm-none-eabi-gcc -mcpu=cortex-m4 -mthumb -T app.ld -nostdlib app.o -o app.elf

app.o: app.c
	arm-none-eabi-gcc -mcpu=cortex-m4 -mthumb -Os -c app.c


boot.elf: boot.o boot.ld memory_map.ld
	arm-none-eabi-gcc -mcpu=cortex-m4 -mthumb -T boot.ld -nostdlib boot.o -o boot.elf

boot.o: boot.c
	arm-none-eabi-gcc -mcpu=cortex-m4 -mthumb -Os -c boot.c

clean:
	rm -f app.o boot.o boot.elf app.elf app.bin

sim :app.elf $(SIM_SCRIPT)
	-ulimit -c 0; renode --console run.resc; 