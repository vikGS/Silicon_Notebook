## Clock (100 MHz)
set_property PACKAGE_PIN W5 [get_ports clk]
set_property IOSTANDARD LVCMOS33 [get_ports clk]
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports clk]

## Reset (center button)
set_property PACKAGE_PIN U18 [get_ports rst]
set_property IOSTANDARD LVCMOS33 [get_ports rst]

## USB-UART
set_property PACKAGE_PIN B18 [get_ports uart_rx]
set_property IOSTANDARD LVCMOS33 [get_ports uart_rx]
set_property PACKAGE_PIN A18 [get_ports uart_tx]
set_property IOSTANDARD LVCMOS33 [get_ports uart_tx]

## LEDs: LD0 = PC->board done, LD1 = board->PC done
set_property PACKAGE_PIN U16 [get_ports led_rx_done]
set_property IOSTANDARD LVCMOS33 [get_ports led_rx_done]
set_property PACKAGE_PIN E19 [get_ports led_tx_done]
set_property IOSTANDARD LVCMOS33 [get_ports led_tx_done]
