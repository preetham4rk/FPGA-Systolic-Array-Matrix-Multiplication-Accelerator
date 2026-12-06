# Vivado Out-of-Context Post-Route Comparison (Basys-3 xc7a35tcpg236-1)
set PART "xc7a35tcpg236-1"
file mkdir reports

proc run_cfg {name top generics} {
    global PART
    read_verilog rtl/processing_element.v
    read_verilog rtl/sequential_mac.v
    read_verilog rtl/systolic_array.v
    read_verilog rtl/input_buffer.v
    read_verilog rtl/data_controller.v
    read_verilog rtl/control_fsm.v
    read_verilog rtl/output_buffer.v
    read_verilog rtl/matrix_accelerator_top.v

    set cmd "synth_design -top $top -part $PART -mode out_of_context $generics"
    eval $cmd
    create_clock -period 10.000 -name clk [get_ports clk]
    opt_design
    place_design
    route_design
    report_utilization -file "reports/util_routed_${name}.rpt"
    report_timing_summary -file "reports/timing_routed_${name}.rpt"
    close_design
}

run_cfg "seq_3x3"      "sequential_mac"         "-generic N=3 -generic DATA_WIDTH=16 -generic ACC_WIDTH=32"
run_cfg "sys_2x2_p0"   "matrix_accelerator_top" "-generic N=2 -generic DATA_WIDTH=16 -generic ACC_WIDTH=32 -generic PIPE_STAGE=0"
run_cfg "sys_3x3_p0"   "matrix_accelerator_top" "-generic N=3 -generic DATA_WIDTH=16 -generic ACC_WIDTH=32 -generic PIPE_STAGE=0"
run_cfg "sys_3x3_p1"   "matrix_accelerator_top" "-generic N=3 -generic DATA_WIDTH=16 -generic ACC_WIDTH=32 -generic PIPE_STAGE=1"
run_cfg "sys_4x4_p0"   "matrix_accelerator_top" "-generic N=4 -generic DATA_WIDTH=16 -generic ACC_WIDTH=32 -generic PIPE_STAGE=0"
exit
