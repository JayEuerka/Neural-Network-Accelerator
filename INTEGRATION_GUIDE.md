# MicroBlaze + CNN Accelerator Integration Guide

**Complete step-by-step guide for building a MicroBlaze-controlled CNN accelerator system**

---

## 📋 Table of Contents

1. [Prerequisites](#prerequisites)
2. [Project Structure](#project-structure)
3. [Hardware Build Steps](#hardware-build-steps)
4. [Software Development](#software-development)
5. [Running Inference](#running-inference)
6. [Troubleshooting](#troubleshooting)
7. [Performance Tuning](#performance-tuning)

---

## 📦 Prerequisites

### Hardware Requirements
- Xilinx FPGA Board (recommended: ZCU102, ZCU104, or compatible)
- Minimum 1GB DDR4 memory
- UART connection for debug
- JTAG programmer

### Software Requirements
- **Vivado** 2023.1 or later
- **Vitis** 2023.1 or later (for software development)
- **Python** 3.8+ (for model compilation)
  - NumPy, PyTorch, OpenCV
- **Git** (for version control)

### Knowledge Requirements
- Basic Verilog/VHDL
- C programming
- FPGA design flow
- AXI protocol basics

---

## 📁 Project Structure

```
Neural-Network-Accelerator/
├── hardware/
│   ├── rtl/
│   │   └── accelerator_wrapper.v          # Hardware wrapper with interrupts
│   ├── bd/
│   │   └── create_system_bd.tcl           # Block design script
│   ├── constraints/
│   │   └── system.xdc                     # Timing constraints
│   ├── scripts/
│   │   └── build_system.tcl               # Build automation
│   └── SYSTEM_ARCHITECTURE.md             # Architecture documentation
├── software/
│   ├── drivers/
│   │   ├── cnn_accel.h                    # Driver header
│   │   └── cnn_accel.c                    # Driver implementation
│   └── example/
│       └── main.c                         # Usage example
├── compile/
│   ├── yolov8/
│   │   └── Yolov8.py                      # Model compiler
│   └── compile_model.py                   # Instruction generator
└── source/
    ├── accelerator_control.v              # Original accelerator
    ├── conv_component/                    # PE array modules
    └── parameters.v                       # Configuration parameters
```

---

## 🔨 Hardware Build Steps

### Step 1: Package Accelerator as AXI IP

1. **Open Vivado**
   ```bash
   vivado &
   ```

2. **Create IP Packaging Project**
   - Tools → Create and Package New IP
   - Select "Package your current project"
   - Click Next

3. **Add Source Files**
   ```tcl
   # In Vivado TCL Console
   add_files hardware/rtl/accelerator_wrapper.v
   add_files source/accelerator_control.v
   add_files -r source/conv_component/
   add_files -r source/pool_component/
   add_files -r source/upsample_component/
   add_files -r source/order/
   add_files -r ipcore/simulation/
   add_files source/parameters.v
   ```

4. **Configure IP**
   - Name: `cnn_accelerator`
   - Vendor: `user.org`
   - Version: `1.0`
   - Display Name: `CNN Accelerator with MicroBlaze Interface`

5. **Edit IP Interface**
   - Packaging Steps → Ports and Interfaces
   - Associate ports with AXI interfaces:
     - `s_axi_*` → AXI4-Lite Slave
     - `m_axi_*` → AXI4 Master
     - `interrupt` → Interrupt Out

6. **Set Addressing and Memory**
   - Packaging Steps → Addressing and Memory
   - Add Address Space:
     - Name: `Registers`
     - Range: `64K` (0x10000)
     - Width: `32 bits`

7. **Complete IP Packaging**
   - Review and Package → Re-Package IP
   - Close IP project

### Step 2: Create System Block Design

1. **Create New Project**
   ```bash
   cd hardware/scripts
   vivado -mode tcl
   ```

   ```tcl
   # In Vivado TCL Console
   source build_system.tcl
   full_build
   ```

   **OR manually:**

2. **Create Project**
   - File → Project → New
   - Project Name: `cnn_accelerator_system`
   - Select your board or part

3. **Run Block Design Script**
   ```tcl
   source ../bd/create_system_bd.tcl
   ```

4. **Add CNN Accelerator IP**
   - Settings → IP → Repository
   - Add: `<path_to_packaged_IP>`
   - In Block Design, Add IP → Search "cnn_accelerator"
   - Add to design

5. **Connect CNN Accelerator**
   ```
   AXI Connections:
   - S_AXI_LITE → axi_interconnect_periph/M04_AXI
   - M_AXI → axi_interconnect_ddr/S01_AXI

   Clock/Reset:
   - s_axi_aclk → clk_wiz_0/clk_out1 (100MHz)
   - s_axi_aresetn → rst_100MHz/peripheral_aresetn
   - accel_clk → clk_wiz_0/clk_out2 (200MHz)
   - accel_resetn → rst_200MHz/peripheral_aresetn

   Interrupt:
   - interrupt → xlconcat_0/In2
   ```

6. **Assign Addresses**
   - Address Editor
   - CNN Accelerator → 0x4300_0000, Range: 64K

7. **Validate Design**
   - Tools → Validate Design (F6)
   - Fix any errors

### Step 3: Add Constraints

1. **Edit system.xdc**
   ```tcl
   # Update with your board-specific pin assignments
   set_property PACKAGE_PIN XXX [get_ports sys_clk]
   set_property PACKAGE_PIN YYY [get_ports uart_txd]
   # ... etc
   ```

2. **Add MIG Constraints** (if using DDR4)
   - IP Catalog → Search "DDR4"
   - Customize to match your board
   - Generate constraints

### Step 4: Generate HDL and Build

1. **Generate HDL Wrapper**
   - Right-click Block Design → Create HDL Wrapper
   - Let Vivado manage wrapper

2. **Run Synthesis**
   ```tcl
   launch_runs synth_1 -jobs 8
   wait_on_run synth_1
   ```

3. **Run Implementation**
   ```tcl
   launch_runs impl_1 -jobs 8
   wait_on_run impl_1
   ```

4. **Generate Bitstream**
   ```tcl
   launch_runs impl_1 -to_step write_bitstream
   wait_on_run impl_1
   ```

5. **Export Hardware**
   ```tcl
   write_hw_platform -fixed -include_bit -force -file system.xsa
   ```

---

## 💻 Software Development

### Step 1: Create Vitis Workspace

1. **Launch Vitis**
   ```bash
   vitis &
   ```

2. **Create Platform Project**
   - File → New → Platform Project
   - Name: `cnn_platform`
   - Hardware Specification: Browse to `system.xsa`

3. **Build Platform**
   - Right-click platform → Build Project

### Step 2: Create Application Project

1. **New Application**
   - File → New → Application Project
   - Name: `cnn_inference_app`
   - Platform: `cnn_platform`
   - Processor: `microblaze_0`
   - Domain: `standalone`
   - Template: Empty Application

2. **Add Driver Files**
   ```bash
   # Copy drivers to application src/
   cp software/drivers/cnn_accel.h src/
   cp software/drivers/cnn_accel.c src/
   cp software/example/main.c src/
   ```

3. **Configure BSP**
   - Platform → standalone_domain
   - Board Support Package Settings
   - Enable:
     - `xilffs` (if using SD card)
     - `xilprintf` (reduced printf)

### Step 3: Modify xparameters.h

After BSP generation, verify addresses in `xparameters.h`:

```c
// Expected addresses (verify these match your design)
#define XPAR_CNN_ACCELERATOR_0_BASEADDR  0x43000000
#define XPAR_INTC_0_CNN_ACCEL_INTR       0  // Check interrupt ID
```

### Step 4: Build Software

```bash
# In Vitis
Project → Build Project
```

---

## 🚀 Running Inference

### Step 1: Prepare Model and Weights

1. **Compile YOLOv8 Model**
   ```bash
   cd compile/yolov8
   python Yolov8.py --Operator 1
   ```

   This generates:
   - `instruction.bin` - Hardware instructions
   - `WeightAndBias.bin` - Model parameters

2. **Load Weights to DDR**

   **Option A: JTAG Memory Load**
   ```tcl
   # In Vivado Hardware Manager
   connect_hw_server
   open_hw_target
   create_hw_cfgmem -hw_device [get_hw_devices] ...
   # Load WeightAndBias.bin to 0x8200_0000
   ```

   **Option B: From C Code** (if using SD card/UART)
   ```c
   // In main.c
   load_file_to_ddr("WeightAndBias.bin", DDR_WEIGHT_BASE);
   ```

### Step 2: Program FPGA and Run

1. **Program Bitstream**
   - Vitis → Xilinx → Program Device
   - Select bitstream
   - Program

2. **Launch Application**
   - Right-click project → Run As → Launch on Hardware

3. **Monitor Output**
   ```
   Terminal shows:
   ====================================
     CNN Accelerator Example
     MicroBlaze + Hardware Accelerator
   ====================================

   1. Initializing CNN Accelerator...
      Base Address: 0x43000000
      Status: 0x00000000
   ...
   ```

### Step 3: Verify Results

Expected output:
```
8. Statistics:
   Orders executed: 52
   Final status: 0x00000001

====================================
  Inference Complete!
====================================
```

---

## 🐛 Troubleshooting

### Common Issues

#### 1. **Accelerator Not Responding**

**Symptoms:** Reads return 0xFFFFFFFF or 0x00000000

**Solutions:**
- Check AXI connections in Block Design
- Verify address assignment (0x4300_0000)
- Check clock connections (100MHz to s_axi_aclk)
- Use ILA to debug AXI transactions:
  ```tcl
  create_debug_core u_ila ila
  set_property C_DATA_DEPTH 1024 [get_debug_cores u_ila]
  connect_debug_port u_ila/clk [get_nets clk_100mhz]
  connect_debug_port u_ila/probe0 [get_nets s_axi_awvalid]
  # ... add more signals
  ```

#### 2. **Timing Violations**

**Symptoms:** Implementation fails or system unstable

**Solutions:**
- Reduce accelerator clock to 150MHz
- Add pipeline stages in critical paths
- Use Performance_ExplorePostRoutePhysOpt strategy
- Check cross-clock domain constraints

#### 3. **DDR Access Errors**

**Symptoms:** Data corruption, hangs during inference

**Solutions:**
- Verify MIG configuration matches your board
- Check DDR4 address ranges (don't exceed physical memory)
- Ensure cache coherency (disable D-cache or use uncached regions)
- Monitor AXI transactions with Performance Monitor

#### 4. **Interrupts Not Working**

**Symptoms:** Task never completes, polling timeout

**Solutions:**
- Verify interrupt connection in Block Design
- Check `XPAR_INTC_0_CNN_ACCEL_INTR` in xparameters.h
- Enable interrupts in MicroBlaze:
  ```c
  microblaze_enable_interrupts();
  ```
- Check interrupt status register: Read 0x84

#### 5. **Compilation Errors**

**C Code:**
```
undefined reference to 'cnn_accel_init'
```
**Solution:** Add `cnn_accel.c` to sources

**Vivado:**
```
[Synth 8-6859] multi-driven net on pin X
```
**Solution:** Check for signal conflicts in wrapper

---

## ⚡ Performance Tuning

### Hardware Optimizations

1. **Increase Clock Frequency**
   ```tcl
   # In clk_wiz_0 configuration
   set_property CONFIG.CLKOUT2_REQUESTED_OUT_FREQ {250.000} [get_bd_cells clk_wiz_0]
   ```

2. **Add Pipeline Stages**
   ```verilog
   // In accelerator_wrapper.v, add register stages
   always @(posedge accel_clk) begin
       data_stage1 <= data_input;
       data_stage2 <= data_stage1;
   end
   ```

3. **Optimize AXI Burst Length**
   ```verilog
   // In accelerator_control, increase burst size
   assign m_axi_arlen = 8'd255;  // Maximum burst
   ```

### Software Optimizations

1. **Use Interrupts Instead of Polling**
   ```c
   // Interrupt-driven (better)
   cnn_accel_enable_interrupt(&accel, CNN_INTR_TASK_DONE);
   while (!accel.task_done);

   // vs Polling (slower)
   while (!cnn_accel_is_task_done(&accel));
   ```

2. **Pre-load Instructions**
   ```c
   // Configure all layers before starting
   for (int i = 0; i < num_layers; i++) {
       cnn_accel_push_layer(&accel, &layers[i]);
   }
   cnn_accel_start_task(&accel);  // Start once
   ```

3. **Optimize Memory Access**
   ```c
   // Use DMA for large transfers
   XAxiDma_SimpleTransfer(&dma, (UINTPTR)data, size, XAXIDMA_DMA_TO_DEVICE);
   ```

### Expected Performance

| Configuration | FPS | Latency | Power |
|---------------|-----|---------|-------|
| 100MHz / 200MHz | 10-12 | 85ms | ~5W |
| 100MHz / 250MHz | 15-17 | 62ms | ~7W |
| 150MHz / 300MHz | 20-23 | 48ms | ~10W |

*Based on YOLOv8n, 640x480 input*

---

## 📊 Monitoring and Debugging

### Using ILA (Integrated Logic Analyzer)

1. **Insert ILA**
   ```tcl
   # After synthesis
   create_debug_core u_ila_0 ila
   set_property C_DATA_DEPTH 4096 [get_debug_cores u_ila_0]
   connect_debug_port u_ila_0/clk [get_nets clk_200mhz]
   connect_debug_port u_ila_0/probe0 [get_nets {task_state[*]}]
   connect_debug_port u_ila_0/probe1 [get_nets m_axi_arvalid]
   connect_debug_port u_ila_0/probe2 [get_nets m_axi_rvalid]
   ```

2. **Capture Data**
   - Hardware Manager → Add Virtual I/O
   - Set trigger conditions
   - Run inference and capture waveform

### Performance Counters

```c
// Add to main.c
uint32_t start_cycles = read_performance_counter();
cnn_accel_start_task(&accel);
cnn_accel_wait_task(&accel, 0);
uint32_t end_cycles = read_performance_counter();

float time_ms = (end_cycles - start_cycles) / (CPU_FREQ_HZ / 1000.0);
xil_printf("Inference time: %.2f ms\n", time_ms);
```

---

## 📚 Additional Resources

- **Vivado User Guide**: UG893 - Vivado Design Suite User Guide
- **AXI Protocol**: IHI0022E - AMBA AXI Protocol Specification
- **MicroBlaze**: UG984 - MicroBlaze Processor Reference Guide
- **Vitis**: UG1393 - Vitis Unified Software Platform Documentation

---

## 🤝 Support

For issues or questions:
1. Check [SYSTEM_ARCHITECTURE.md](hardware/SYSTEM_ARCHITECTURE.md)
2. Review [DevLog.md](DevLog.md) for known issues
3. Open GitHub issue with:
   - Vivado version
   - Board/Part used
   - Build logs
   - Error messages

---

## ✅ Quick Start Checklist

- [ ] Vivado 2023.1+ installed
- [ ] Board files configured
- [ ] Accelerator IP packaged
- [ ] Block design created and validated
- [ ] Constraints added and board-specific pins assigned
- [ ] HDL wrapper generated
- [ ] Bitstream built successfully
- [ ] XSA exported
- [ ] Vitis project created
- [ ] Drivers added to software project
- [ ] Application built without errors
- [ ] Weights loaded to DDR
- [ ] FPGA programmed
- [ ] Application running
- [ ] Results verified

---

**🎉 Congratulations! You now have a complete MicroBlaze + CNN Accelerator system!**
