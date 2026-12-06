# =============================================================================
# Vivado IP Integrator Script: MicroBlaze + AXI4-Lite Systolic Array SoC
# Target: Basys-3 (xc7a35tcpg236-1)
# Usage: vivado -mode batch -source scripts/vivado_microblaze_bd.tcl
# =============================================================================

set PROJ_NAME "mb_systolic_soc"
set PROJ_DIR  "./vivado_mb_proj"
set PART      "xc7a35tcpg236-1"

create_project $PROJ_NAME $PROJ_DIR -part $PART -force

# Add RTL sources
add_files -norecurse [list \
    rtl/processing_element.v \
    rtl/systolic_array.v \
    rtl/input_buffer.v \
    rtl/data_controller.v \
    rtl/control_fsm.v \
    rtl/output_buffer.v \
    rtl/matrix_accelerator_top.v \
    rtl/axi_systolic_wrapper.v \
]
update_compile_order -fileset sources_1

# Create Block Design
create_bd_design "system"

# 1. MicroBlaze Processor + Local Memory
create_bd_cell -type ip -vlnv xilinx.com:ip:microblaze:11.0 microblaze_0
apply_bd_automation -rule xilinx.com:bd_rule:microblaze -config { \
    axi_intc {0} axi_periph {Enabled} cache {None} clk {New Clocking Wizard (100 MHz)} \
    cores {1} debug_module {Debug Only} ecc {None} local_mem {16KB} preset {None} \
} [get_bd_cells microblaze_0]

# 2. Add AXI4-Lite Systolic Array Wrapper as RTL Module Reference
create_bd_cell -type module -reference axi_systolic_wrapper axi_systolic_0

# 3. Connect Systolic Array to MicroBlaze AXI Interconnect
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config { \
    Clk_master {Auto} Clk_slave {Auto} Clk_xbar {Auto} \
    Master {/microblaze_0 (Periph)} Slave {/axi_systolic_0/s_axi} \
    ddr_seg {Auto} intc_ip {New AXI Interconnect} master_apm {0} \
} [get_bd_intf_pins axi_systolic_0/s_axi]

# 4. Assign Base Address 0x44A00000 (matches sw/main.c)
assign_bd_address -target_address_space /microblaze_0/Data [get_bd_addr_segs axi_systolic_0/s_axi/reg0] -force
set_property offset 0x44A00000 [get_bd_addr_segs {microblaze_0/Data/SEG_axi_systolic_0_reg0}]

# 5. Export external clock & reset ports
make_bd_intf_pins_external [get_bd_intf_pins clk_wiz_1/CLK_IN1_D]
create_bd_port -dir I -type rst ext_reset_in
connect_bd_net [get_bd_ports ext_reset_in] [get_bd_pins rst_clk_wiz_1_100M/ext_reset_in]

validate_bd_design
save_bd_design
make_wrapper -files [get_files $PROJ_DIR/$PROJ_NAME.srcs/sources_1/bd/system/system.bd] -top -import
exit
