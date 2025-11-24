################################################################
# Vivado Block Design TCL Script
# MicroBlaze + CNN Accelerator System
#
# Usage in Vivado TCL Console:
#   source create_system_bd.tcl
#   create_microblaze_accel_system
#
# Target Board: Xilinx ZCU102 or custom board with:
#   - DDR4 support
#   - UART for debug
#   - 200MHz capable clock
################################################################

proc create_microblaze_accel_system {} {

    # Create Block Design
    create_bd_design "system_bd"

    ################################################################
    # Create Clock and Reset Infrastructure
    ################################################################

    # Create Clock Wizard for multiple clock domains
    create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz:6.0 clk_wiz_0
    set_property -dict [list \
        CONFIG.PRIM_IN_FREQ {100.000} \
        CONFIG.CLKOUT1_REQUESTED_OUT_FREQ {100.000} \
        CONFIG.CLKOUT2_USED {true} \
        CONFIG.CLKOUT2_REQUESTED_OUT_FREQ {200.000} \
        CONFIG.CLKOUT3_USED {false} \
        CONFIG.RESET_TYPE {ACTIVE_LOW} \
        CONFIG.RESET_PORT {resetn} \
    ] [get_bd_cells clk_wiz_0]

    # Create Processor System Reset for 100MHz domain
    create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 rst_100MHz

    # Create Processor System Reset for 200MHz domain
    create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 rst_200MHz

    ################################################################
    # Create MicroBlaze Subsystem
    ################################################################

    # Create MicroBlaze
    create_bd_cell -type ip -vlnv xilinx.com:ip:microblaze:11.0 microblaze_0
    set_property -dict [list \
        CONFIG.C_USE_BARREL {1} \
        CONFIG.C_USE_DIV {1} \
        CONFIG.C_USE_HW_MUL {2} \
        CONFIG.C_USE_FPU {0} \
        CONFIG.C_USE_REORDER_INSTR {0} \
        CONFIG.C_USE_ICACHE {1} \
        CONFIG.C_CACHE_BYTE_SIZE {16384} \
        CONFIG.C_ICACHE_LINE_LEN {8} \
        CONFIG.C_USE_DCACHE {1} \
        CONFIG.C_DCACHE_BYTE_SIZE {16384} \
        CONFIG.C_DCACHE_LINE_LEN {8} \
        CONFIG.C_USE_MMU {0} \
        CONFIG.C_USE_INTERRUPT {1} \
    ] [get_bd_cells microblaze_0]

    # Create Local Memory Bus (LMB) for MicroBlaze
    create_bd_cell -type ip -vlnv xilinx.com:ip:lmb_v10:3.0 dlmb_v10
    create_bd_cell -type ip -vlnv xilinx.com:ip:lmb_v10:3.0 ilmb_v10

    create_bd_cell -type ip -vlnv xilinx.com:ip:lmb_bram_if_cntlr:4.0 dlmb_bram_if_cntlr
    set_property -dict [list CONFIG.C_ECC {0}] [get_bd_cells dlmb_bram_if_cntlr]

    create_bd_cell -type ip -vlnv xilinx.com:ip:lmb_bram_if_cntlr:4.0 ilmb_bram_if_cntlr
    set_property -dict [list CONFIG.C_ECC {0}] [get_bd_cells ilmb_bram_if_cntlr]

    create_bd_cell -type ip -vlnv xilinx.com:ip:blk_mem_gen:8.4 lmb_bram
    set_property -dict [list \
        CONFIG.Memory_Type {True_Dual_Port_RAM} \
        CONFIG.use_bram_block {BRAM_Controller} \
    ] [get_bd_cells lmb_bram]

    ################################################################
    # Create MicroBlaze Debug Module (MDM)
    ################################################################

    create_bd_cell -type ip -vlnv xilinx.com:ip:mdm:3.2 mdm_1
    set_property -dict [list \
        CONFIG.C_USE_UART {1} \
    ] [get_bd_cells mdm_1]

    ################################################################
    # Create AXI Interconnect for Peripherals
    ################################################################

    create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_periph
    set_property -dict [list \
        CONFIG.NUM_MI {5} \
        CONFIG.NUM_SI {1} \
    ] [get_bd_cells axi_interconnect_periph]

    ################################################################
    # Create AXI Interconnect for DDR
    ################################################################

    create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_ddr
    set_property -dict [list \
        CONFIG.NUM_MI {1} \
        CONFIG.NUM_SI {2} \
        CONFIG.STRATEGY {2} \
    ] [get_bd_cells axi_interconnect_ddr]

    ################################################################
    # Create Peripherals
    ################################################################

    # AXI Timer
    create_bd_cell -type ip -vlnv xilinx.com:ip:axi_timer:2.0 axi_timer_0

    # AXI UART Lite
    create_bd_cell -type ip -vlnv xilinx.com:ip:axi_uartlite:2.0 axi_uartlite_0
    set_property -dict [list \
        CONFIG.C_BAUDRATE {115200} \
    ] [get_bd_cells axi_uartlite_0]

    # AXI Interrupt Controller
    create_bd_cell -type ip -vlnv xilinx.com:ip:axi_intc:4.1 axi_intc_0
    set_property -dict [list \
        CONFIG.C_IRQ_CONNECTION {1} \
    ] [get_bd_cells axi_intc_0]

    # AXI GPIO (for LEDs or other debug)
    create_bd_cell -type ip -vlnv xilinx.com:ip:axi_gpio:2.0 axi_gpio_0
    set_property -dict [list \
        CONFIG.C_GPIO_WIDTH {8} \
        CONFIG.C_ALL_OUTPUTS {1} \
    ] [get_bd_cells axi_gpio_0]

    ################################################################
    # Create DDR4 Controller (Placeholder - adjust for your board)
    ################################################################

    # Note: This is a simplified example.
    # For actual implementation, use your board's DDR4 IP configuration
    create_bd_cell -type ip -vlnv xilinx.com:ip:mig_7series:4.2 mig_7series_0
    # Or for UltraScale+:
    # create_bd_cell -type ip -vlnv xilinx.com:ip:ddr4:2.2 ddr4_0

    # Configure according to your board's DDR specifications
    # This needs to be customized based on your hardware

    ################################################################
    # Create CNN Accelerator Wrapper (Custom IP)
    ################################################################

    # Note: First, package the accelerator_wrapper.v as an AXI IP
    # Tools -> Create and Package New IP -> Package your current project
    # After packaging, add it here:

    # Assuming the IP is already packaged as "user.org:user:accelerator_wrapper:1.0"
    # create_bd_cell -type ip -vlnv user.org:user:accelerator_wrapper:1.0 cnn_accelerator_0

    # For now, create a placeholder (you'll replace this with actual IP)
    puts "INFO: CNN Accelerator IP needs to be packaged and added manually"
    puts "      Path: hardware/rtl/accelerator_wrapper.v"

    ################################################################
    # Create Concat for Interrupts
    ################################################################

    create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
    set_property -dict [list CONFIG.NUM_PORTS {4}] [get_bd_cells xlconcat_0]

    ################################################################
    # Make External Ports
    ################################################################

    # System clock and reset
    create_bd_port -dir I -type clk sys_clk
    set_property CONFIG.FREQ_HZ 100000000 [get_bd_ports sys_clk]
    create_bd_port -dir I -type rst sys_resetn
    set_property CONFIG.POLARITY ACTIVE_LOW [get_bd_ports sys_resetn]

    # UART
    create_bd_intf_port -mode Master -vlnv xilinx.com:interface:uart_rtl:1.0 uart

    # DDR4 (customize based on your board)
    # create_bd_intf_port -mode Master -vlnv xilinx.com:interface:ddr4_rtl:1.0 ddr4_sdram

    # GPIO
    create_bd_intf_port -mode Master -vlnv xilinx.com:interface:gpio_rtl:1.0 gpio

    ################################################################
    # Connect Clock and Reset
    ################################################################

    # Connect input clock to Clock Wizard
    connect_bd_net [get_bd_ports sys_clk] [get_bd_pins clk_wiz_0/clk_in1]
    connect_bd_net [get_bd_ports sys_resetn] [get_bd_pins clk_wiz_0/resetn]

    # Connect Clock Wizard outputs to reset modules
    connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_pins rst_100MHz/slowest_sync_clk]
    connect_bd_net [get_bd_pins clk_wiz_0/clk_out2] [get_bd_pins rst_200MHz/slowest_sync_clk]
    connect_bd_net [get_bd_pins clk_wiz_0/locked] [get_bd_pins rst_100MHz/dcm_locked]
    connect_bd_net [get_bd_pins clk_wiz_0/locked] [get_bd_pins rst_200MHz/dcm_locked]
    connect_bd_net [get_bd_ports sys_resetn] [get_bd_pins rst_100MHz/ext_reset_in]
    connect_bd_net [get_bd_ports sys_resetn] [get_bd_pins rst_200MHz/ext_reset_in]

    ################################################################
    # Connect MicroBlaze
    ################################################################

    # Clock and reset
    connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_pins microblaze_0/Clk]
    connect_bd_net [get_bd_pins rst_100MHz/mb_reset] [get_bd_pins microblaze_0/Reset]

    # LMB connections
    connect_bd_intf_net [get_bd_intf_pins microblaze_0/DLMB] [get_bd_intf_pins dlmb_v10/LMB_M]
    connect_bd_intf_net [get_bd_intf_pins microblaze_0/ILMB] [get_bd_intf_pins ilmb_v10/LMB_M]

    connect_bd_intf_net [get_bd_intf_pins dlmb_v10/LMB_Sl_0] [get_bd_intf_pins dlmb_bram_if_cntlr/SLMB]
    connect_bd_intf_net [get_bd_intf_pins ilmb_v10/LMB_Sl_0] [get_bd_intf_pins ilmb_bram_if_cntlr/SLMB]

    connect_bd_intf_net [get_bd_intf_pins dlmb_bram_if_cntlr/BRAM_PORT] [get_bd_intf_pins lmb_bram/BRAM_PORTA]
    connect_bd_intf_net [get_bd_intf_pins ilmb_bram_if_cntlr/BRAM_PORT] [get_bd_intf_pins lmb_bram/BRAM_PORTB]

    # Connect LMB clocks
    connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_pins dlmb_v10/LMB_Clk]
    connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_pins ilmb_v10/LMB_Clk]
    connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_pins dlmb_bram_if_cntlr/LMB_Clk]
    connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_pins ilmb_bram_if_cntlr/LMB_Clk]

    # Connect LMB resets
    connect_bd_net [get_bd_pins rst_100MHz/bus_struct_reset] [get_bd_pins dlmb_v10/SYS_Rst]
    connect_bd_net [get_bd_pins rst_100MHz/bus_struct_reset] [get_bd_pins ilmb_v10/SYS_Rst]

    # Debug connection
    connect_bd_intf_net [get_bd_intf_pins mdm_1/MBDEBUG_0] [get_bd_intf_pins microblaze_0/DEBUG]

    ################################################################
    # Connect AXI Interconnects
    ################################################################

    # MicroBlaze to peripheral interconnect
    connect_bd_intf_net [get_bd_intf_pins microblaze_0/M_AXI_DP] [get_bd_intf_pins axi_interconnect_periph/S00_AXI]

    # Peripheral interconnect to slaves
    connect_bd_intf_net [get_bd_intf_pins axi_interconnect_periph/M00_AXI] [get_bd_intf_pins axi_timer_0/S_AXI]
    connect_bd_intf_net [get_bd_intf_pins axi_interconnect_periph/M01_AXI] [get_bd_intf_pins axi_uartlite_0/S_AXI]
    connect_bd_intf_net [get_bd_intf_pins axi_interconnect_periph/M02_AXI] [get_bd_intf_pins axi_intc_0/s_axi]
    connect_bd_intf_net [get_bd_intf_pins axi_interconnect_periph/M03_AXI] [get_bd_intf_pins axi_gpio_0/S_AXI]
    # M04_AXI will connect to CNN Accelerator

    # Clock connections for peripheral interconnect
    connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_pins axi_interconnect_periph/ACLK]
    connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_pins axi_interconnect_periph/S00_ACLK]
    connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_pins axi_interconnect_periph/M00_ACLK]
    connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_pins axi_interconnect_periph/M01_ACLK]
    connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_pins axi_interconnect_periph/M02_ACLK]
    connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_pins axi_interconnect_periph/M03_ACLK]
    connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_pins axi_interconnect_periph/M04_ACLK]

    # Reset connections for peripheral interconnect
    connect_bd_net [get_bd_pins rst_100MHz/peripheral_aresetn] [get_bd_pins axi_interconnect_periph/ARESETN]
    connect_bd_net [get_bd_pins rst_100MHz/peripheral_aresetn] [get_bd_pins axi_interconnect_periph/S00_ARESETN]
    connect_bd_net [get_bd_pins rst_100MHz/peripheral_aresetn] [get_bd_pins axi_interconnect_periph/M00_ARESETN]
    connect_bd_net [get_bd_pins rst_100MHz/peripheral_aresetn] [get_bd_pins axi_interconnect_periph/M01_ARESETN]
    connect_bd_net [get_bd_pins rst_100MHz/peripheral_aresetn] [get_bd_pins axi_interconnect_periph/M02_ARESETN]
    connect_bd_net [get_bd_pins rst_100MHz/peripheral_aresetn] [get_bd_pins axi_interconnect_periph/M03_ARESETN]
    connect_bd_net [get_bd_pins rst_100MHz/peripheral_aresetn] [get_bd_pins axi_interconnect_periph/M04_ARESETN]

    # Connect peripheral clocks
    connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_pins axi_timer_0/s_axi_aclk]
    connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_pins axi_uartlite_0/s_axi_aclk]
    connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_pins axi_intc_0/s_axi_aclk]
    connect_bd_net [get_bd_pins clk_wiz_0/clk_out1] [get_bd_pins axi_gpio_0/s_axi_aclk]

    # Connect peripheral resets
    connect_bd_net [get_bd_pins rst_100MHz/peripheral_aresetn] [get_bd_pins axi_timer_0/s_axi_aresetn]
    connect_bd_net [get_bd_pins rst_100MHz/peripheral_aresetn] [get_bd_pins axi_uartlite_0/s_axi_aresetn]
    connect_bd_net [get_bd_pins rst_100MHz/peripheral_aresetn] [get_bd_pins axi_intc_0/s_axi_aresetn]
    connect_bd_net [get_bd_pins rst_100MHz/peripheral_aresetn] [get_bd_pins axi_gpio_0/s_axi_aresetn]

    ################################################################
    # Connect Interrupts
    ################################################################

    # Connect interrupt sources to concat
    connect_bd_net [get_bd_pins axi_timer_0/interrupt] [get_bd_pins xlconcat_0/In0]
    connect_bd_net [get_bd_pins axi_uartlite_0/interrupt] [get_bd_pins xlconcat_0/In1]
    # In2 and In3 will connect to CNN Accelerator interrupt

    # Connect concat output to interrupt controller
    connect_bd_net [get_bd_pins xlconcat_0/dout] [get_bd_pins axi_intc_0/intr]

    # Connect interrupt controller to MicroBlaze
    connect_bd_net [get_bd_pins axi_intc_0/irq] [get_bd_pins microblaze_0/INTERRUPT]

    ################################################################
    # Connect External Ports
    ################################################################

    connect_bd_intf_net [get_bd_intf_ports uart] [get_bd_intf_pins axi_uartlite_0/UART]
    connect_bd_intf_net [get_bd_intf_ports gpio] [get_bd_intf_pins axi_gpio_0/GPIO]

    ################################################################
    # Configure Address Assignments
    ################################################################

    assign_bd_address [get_bd_addr_segs {axi_timer_0/S_AXI/Reg }]
    set_property offset 0x41000000 [get_bd_addr_segs {microblaze_0/Data/SEG_axi_timer_0_Reg}]
    set_property range 64K [get_bd_addr_segs {microblaze_0/Data/SEG_axi_timer_0_Reg}]

    assign_bd_address [get_bd_addr_segs {axi_uartlite_0/S_AXI/Reg }]
    set_property offset 0x40000000 [get_bd_addr_segs {microblaze_0/Data/SEG_axi_uartlite_0_Reg}]
    set_property range 64K [get_bd_addr_segs {microblaze_0/Data/SEG_axi_uartlite_0_Reg}]

    assign_bd_address [get_bd_addr_segs {axi_intc_0/S_AXI/Reg }]
    set_property offset 0x42000000 [get_bd_addr_segs {microblaze_0/Data/SEG_axi_intc_0_Reg}]
    set_property range 64K [get_bd_addr_segs {microblaze_0/Data/SEG_axi_intc_0_Reg}]

    assign_bd_address [get_bd_addr_segs {axi_gpio_0/S_AXI/Reg }]
    set_property offset 0x40010000 [get_bd_addr_segs {microblaze_0/Data/SEG_axi_gpio_0_Reg}]
    set_property range 64K [get_bd_addr_segs {microblaze_0/Data/SEG_axi_gpio_0_Reg}]

    # CNN Accelerator will be at 0x43000000 (64KB)

    ################################################################
    # Validate and Save
    ################################################################

    regenerate_bd_layout
    validate_bd_design
    save_bd_design

    puts "INFO: Block Design created successfully!"
    puts "INFO: Next steps:"
    puts "      1. Package accelerator_wrapper.v as AXI IP"
    puts "      2. Add CNN Accelerator IP to design"
    puts "      3. Connect CNN Accelerator:"
    puts "         - S_AXI to axi_interconnect_periph/M04_AXI"
    puts "         - M_AXI to axi_interconnect_ddr/S01_AXI"
    puts "         - interrupt to xlconcat_0/In2"
    puts "         - accel_clk to clk_wiz_0/clk_out2 (200MHz)"
    puts "      4. Configure DDR4 controller for your board"
    puts "      5. Create HDL wrapper and generate bitstream"
}

# Run the procedure
create_microblaze_accel_system
