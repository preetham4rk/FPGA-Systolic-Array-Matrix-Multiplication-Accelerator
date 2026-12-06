# Vivado Non-Project Flow: Synthesis -> Implementation -> Bitstream (Basys-3)
# Usage: vivado -mode batch -source scripts/vivado_synth.tcl

set PART "xc7a35tcpg236-1"
set TOP  "basys3_uart_top"

read_verilog rtl/processing_element.v
read_verilog rtl/systolic_array.v
read_verilog rtl/input_buffer.v
read_verilog rtl/data_controller.v
read_verilog rtl/control_fsm.v
read_verilog rtl/output_buffer.v
read_verilog rtl/matrix_accelerator_top.v
read_verilog rtl/uart_rx.v
read_verilog rtl/uart_tx.v
read_verilog rtl/basys3_uart_top.v
read_xdc constraints/basys3.xdc

synth_design -top $TOP -part $PART -generic N=3 -generic DATA_WIDTH=16 -generic ACC_WIDTH=32 -generic PIPE_STAGE=1

opt_design
place_design
route_design

file mkdir reports
report_utilization -file reports/utilization_3x3.rpt
report_timing_summary -file reports/timing_3x3.rpt

write_bitstream -force reports/matrix_accelerator_top.bit
exit
