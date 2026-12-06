## Basys-3 (Artix-7 xc7a35tcpg236-1) Constraints
set_property -dict { PACKAGE_PIN W5   IOSTANDARD LVCMOS33 } [get_ports clk]
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports clk]

set_property -dict { PACKAGE_PIN U18  IOSTANDARD LVCMOS33 } [get_ports btnC]
set_property -dict { PACKAGE_PIN B18  IOSTANDARD LVCMOS33 } [get_ports RsRx]
set_property -dict { PACKAGE_PIN A18  IOSTANDARD LVCMOS33 } [get_ports RsTx]
set_property -dict { PACKAGE_PIN U16  IOSTANDARD LVCMOS33 } [get_ports led_done]

## Input/Output Delay Constraints for Asynchronous UART & Pushbutton I/O
set_input_delay  -clock sys_clk_pin -max 2.000 [get_ports {btnC RsRx}]
set_input_delay  -clock sys_clk_pin -min 0.000 [get_ports {btnC RsRx}]
set_output_delay -clock sys_clk_pin -max 2.000 [get_ports {RsTx led_done}]
set_output_delay -clock sys_clk_pin -min 0.000 [get_ports {RsTx led_done}]

