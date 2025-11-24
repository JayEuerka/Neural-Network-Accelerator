# MicroBlaze + CNN Accelerator System Architecture

## 系统概览

```
┌─────────────────────────────────────────────────────────────────┐
│                      MicroBlaze Subsystem                        │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐     │
│  │  MicroBlaze  │───→│ AXI Interconnect │←→│    DDR4      │     │
│  │    Core      │    │                │    │  Controller  │     │
│  └──────────────┘    └────────┬───────┘    └──────────────┘     │
│         ↓                     │                                  │
│  ┌──────────────┐            │                                  │
│  │    UART      │            │                                  │
│  │   Debug      │            │                                  │
│  └──────────────┘            │                                  │
└─────────────────────────────┼──────────────────────────────────┘
                                │ AXI-lite Control Bus
                                │
┌─────────────────────────────┼──────────────────────────────────┐
│                              ↓                                   │
│              CNN Accelerator Control Interface                   │
│  ┌──────────────────────────────────────────────────────┐      │
│  │  AXI-lite Slave (Register Interface)                 │      │
│  │  - Control Registers                                 │      │
│  │  - Status Registers                                  │      │
│  │  - Instruction RAM                                   │      │
│  └─────────────────┬────────────────────────────────────┘      │
│                    ↓                                             │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │         Accelerator Core (accelerator_control)          │   │
│  │  ┌──────────┐  ┌──────────┐  ┌──────────┐             │   │
│  │  │ PE Array │  │  Memory  │  │ Operator │             │   │
│  │  │  (16x3x3)│  │ Control  │  │  Units   │             │   │
│  │  └──────────┘  └──────────┘  └──────────┘             │   │
│  └─────────────────┬────────────────────────────────────┬──┘   │
│                    │ AXI4 Master (DDR Access)          │       │
└────────────────────┼────────────────────────────────────┼───────┘
                     │                                    │
                     ↓                                    ↓
              ┌────────────────────────────────────────────┐
              │         DDR4 Memory (Shared)                │
              │  - Input Features                           │
              │  - Weights & Bias                           │
              │  - Output Features                          │
              └────────────────────────────────────────────┘
```

## 内存映射

### MicroBlaze 地址空间

| 地址范围 | 模块 | 大小 | 说明 |
|----------|------|------|------|
| 0x0000_0000 - 0x0000_FFFF | MicroBlaze LMB BRAM | 64KB | 程序和数据存储 |
| 0x4000_0000 - 0x4000_0FFF | UART Lite | 4KB | 调试串口 |
| 0x4100_0000 - 0x4100_0FFF | Timer | 4KB | 系统定时器 |
| 0x4200_0000 - 0x4200_00FF | Interrupt Controller | 256B | 中断控制器 |
| 0x4300_0000 - 0x4300_FFFF | **CNN Accelerator** | 64KB | 加速器控制接口 |
| 0x8000_0000 - 0xBFFF_FFFF | DDR4 | 1GB | 共享内存 |

### 加速器寄存器映射 (Base: 0x4300_0000)

| 偏移地址 | 寄存器名 | 访问 | 说明 |
|----------|----------|------|------|
| 0x00 | ORDER | R/W | 操作类型 (1=CONV, 2=ADD, 3=POOL, 4=UPSAMPLE, 5=FINISH) |
| 0x04 | FIBA | R/W | 特征输入基地址 |
| 0x08 | FIPN | R/W | 输入 Patch 数量 |
| 0x0C | FOPN | R/W | 输出 Patch 数量 |
| 0x10 | FDP | R/W | 双 Patch 标志 |
| 0x14 | FPN | R/W | Patch 总数 |
| 0x18 | ROWS | R/W | 特征图行数 |
| 0x1C | COLS | R/W | 特征图列数 |
| 0x20 | WQS | R/W | 权重量化位数 |
| 0x24 | FIQS | R/W | 输入特征量化位数 |
| 0x28 | FOQS | R/W | 输出特征量化位数 |
| 0x2C | MS | R/W | 掩码步长 |
| 0x30 | RETAD | R/W | 返回地址 |
| 0x34 | RETPN | R/W | 返回 Patch 数量 |
| 0x38 | PADS | R/W | 填充大小 |
| 0x3C | WLEN | R/W | 权重数据长度 |
| 0x40 | ACT | R/W | 激活函数使能 |
| 0x44 | ID | R/W | 指令 ID |
| 0x48 | PUSH_ORDER | W | 推送指令 (写任意值) |
| 0x4C | - | - | 保留 |
| 0x50 | TASK_START | W | 启动任务 (写任意值) |
| 0x54 | REFRESH_ORDER | W | 刷新指令队列 (写任意值) |
| 0x58 | - | - | 保留 |
| 0x5C | - | - | 保留 |
| 0x60 | - | - | 保留 |
| 0x64 | ACCELERATOR_RESTART | W | 加速器重启 (写任意值) |
| 0x68 | NEGTH | R/W | 负阈值 (有符号) |
| 0x6C | - | - | 保留 |
| 0x70 | OPTV | R/W | 输出到视频流 |
| 0x74-0x7C | - | - | 保留 |
| 0x80 | STATUS | R | 状态寄存器 |
| 0x84 | INTR_STATUS | R | 中断状态 |
| 0x88 | INTR_ENABLE | R/W | 中断使能 |
| 0x8C | TASK_DONE | R | 任务完成标志 |

### STATUS 寄存器 (0x80) 位定义

| 位 | 名称 | 说明 |
|----|------|------|
| [2:0] | TASK_STATE | 任务状态 (0=IDLE, 1=WAIT_ORDER, 2=CONV, 3=ADD, 4=OPERATOR) |
| [5:3] | CONV_STATE | 卷积状态 |
| 6 | BUSY | 加速器忙标志 |
| 7 | ERROR | 错误标志 |
| [15:8] | ORDER_CNT | 已执行指令计数 |
| [31:16] | - | 保留 |

### INTR_STATUS/ENABLE (0x84/0x88) 位定义

| 位 | 名称 | 说明 |
|----|------|------|
| 0 | TASK_DONE | 任务完成中断 |
| 1 | ORDER_DONE | 单条指令完成中断 |
| 2 | ERROR | 错误中断 |
| [31:3] | - | 保留 |

## DDR4 内存布局

```
0x8000_0000  ┌────────────────────────────┐
             │  MicroBlaze 代码和数据      │
             │  (预留 16MB)               │
0x8100_0000  ├────────────────────────────┤
             │  输入图像 / 特征图          │
             │  (16MB)                    │
0x8200_0000  ├────────────────────────────┤
             │  权重和偏置                 │
             │  (32MB, 从 Python 加载)     │
0x8400_0000  ├────────────────────────────┤
             │  中间特征图缓存             │
             │  (动态分配, 最大 128MB)     │
0x8C00_0000  ├────────────────────────────┤
             │  输出结果缓存               │
             │  (16MB)                    │
0x8D00_0000  └────────────────────────────┘
```

## 工作流程

### 初始化流程

1. MicroBlaze 启动，初始化外设
2. 通过 UART 或 SD 卡加载权重数据到 DDR (0x8200_0000)
3. 配置加速器寄存器
4. 写入 REFRESH_ORDER 清空指令队列

### 推理流程

1. MicroBlaze 将输入图像写入 DDR (0x8100_0000)
2. 对每一层操作：
   ```c
   // 配置卷积层参数
   write_reg(ORDER, 1);              // CONVOLUTION
   write_reg(FIBA, input_addr);
   write_reg(RETAD, output_addr);
   write_reg(ROWS, height);
   write_reg(COLS, width);
   // ... 其他参数
   write_reg(PUSH_ORDER, 1);         // 推送指令
   ```
3. 写入所有层的指令后，写 TASK_START 启动
4. 等待中断或轮询 TASK_DONE
5. 从 DDR 读取结果进行后处理

### 中断处理

```c
void accelerator_isr() {
    uint32_t status = read_reg(INTR_STATUS);

    if (status & 0x1) {  // TASK_DONE
        // 所有指令执行完成
        task_complete = 1;
    }

    if (status & 0x2) {  // ORDER_DONE
        // 单条指令完成（可选）
        order_count++;
    }

    if (status & 0x4) {  // ERROR
        // 错误处理
        handle_error();
    }

    // 清除中断状态
    write_reg(INTR_STATUS, status);
}
```

## 时钟和复位

- **MicroBlaze 时钟**: 100 MHz
- **加速器时钟**: 200 MHz (独立时钟域)
- **DDR4 控制器**: 300 MHz (UI 时钟 75 MHz)
- **复位**: 异步复位，同步释放

## AXI 总线配置

### AXI-lite (控制总线)
- 地址位宽: 32 位
- 数据位宽: 32 位
- 协议: AXI4-lite

### AXI4 (数据总线 - 加速器到 DDR)
- 地址位宽: 32 位
- 数据位宽: 512 位
- Burst 长度: 最大 256
- 读写分离通道

### AXI4 (数据总线 - MicroBlaze 到 DDR)
- 地址位宽: 32 位
- 数据位宽: 32 位 (或 64 位)
- Burst 长度: 最大 16

## 性能估算

- **MicroBlaze 指令发送延迟**: ~500 ns/指令
- **加速器卷积层延迟**: 取决于特征图大小
  - 示例: 80x80x16 输入 → 约 1.2 ms @ 200MHz
- **DDR 带宽**:
  - 加速器: ~10 GB/s (512位 @ 200MHz)
  - MicroBlaze: ~400 MB/s (32位 @ 100MHz)

## 调试接口

- **UART**: 115200 波特率，用于日志输出
- **JTAG**: MicroBlaze 程序下载和调试
- **ILA**: Vivado 集成逻辑分析器（可选）

## 下一步

查看以下文件了解具体实现：
- `hardware/rtl/accelerator_wrapper.v` - 加速器包装模块
- `hardware/bd/system_bd.tcl` - Vivado Block Design 脚本
- `software/drivers/cnn_accel.h` - C 驱动头文件
- `hardware/constraints/system.xdc` - 约束文件
