# 单周期 CPU 设计实验报告

<div style="text-align:center">
    王艺杭<br>
    2023202316
</div>

## 实验目标

设计并实现一个单周期 MIPS CPU，支持以下指令集：
- **算术运算**: `addu`, `subu`, `addi` (额外支持)
- **逻辑运算**: `ori`, `lui`
- **数据传输**: `lw`, `sw`
- **分支跳转**: `beq`, `j`, `jal`, `jr`
- **系统调用**: `syscall` (用于结束仿真)

实验要求 CPU 在 Vivado 环境下进行仿真，并与 MARS 模拟器的运行结果（数据段内存）进行比对验证。

## 整体架构设计

本设计采用标准的 MIPS 单周期数据通路结构。CPU 主要由以下几个核心模块组成，通过顶层模块 `singleCycle.v` 进行连接：

1.  **PC (Program Counter)**: 维护当前指令地址，支持复位和下一跳地址更新。
2.  **IM (Instruction Memory)**: 指令存储器，只读，从外部文件加载机器码。
3.  **GR (General Purpose Registers)**: 通用寄存器堆，包含 32 个 32 位寄存器。
4.  **ALU (Arithmetic Logic Unit)**: 执行算术和逻辑运算。
5.  **DM (Data Memory)**: 数据存储器，支持读写操作。
6.  **CU (Control Unit)**: 控制单元，根据指令操作码生成控制信号。
7.  **ALU Control**: 根据 CU 的 ALUOp 和指令的 funct 域生成具体的 ALU 操作码。

## 控制信号设计

控制单元 (CU) 是 CPU 的大脑，负责根据指令的 Opcode (和 Funct) 生成各个模块的控制信号。

### 控制信号定义

| 信号名       | 位宽 | 描述                                                         |
| :----------- | :--- | :----------------------------------------------------------- |
| `regdst`     | 2    | 寄存器写入目标选择：`00`=Rt, `01`=Rd, `10`=$31 (ra)          |
| `alusrc`     | 1    | ALU 第二个操作数选择：`0`=Rt数据, `1`=立即数                 |
| `memtoreg`   | 2    | 写入寄存器的数据来源：`00`=ALU结果, `01`=内存数据, `10`=PC+4 |
| `regwrite`   | 1    | 寄存器堆写使能                                               |
| `memread`    | 1    | 数据存储器读使能                                             |
| `memwrite`   | 1    | 数据存储器写使能                                             |
| `branch`     | 1    | 分支指令标志 (beq)                                           |
| `jump`       | 1    | 跳转指令标志 (j, jal, jr)                                    |
| `jr_control` | 1    | 寄存器跳转标志 (jr)                                          |
| `aluop`      | 3    | ALU 操作类型编码                                             |

### 指令控制逻辑真值表

| 指令       | Opcode | RegDst   | ALUSrc | MemToReg  | RegWrite | MemRead | MemWrite | Branch | Jump | ALUOp  | 说明                |
| :--------- | :----- | :------- | :----- | :-------- | :------- | :------ | :------- | :----- | :--- | :----- | :------------------ |
| **R-type** | 000000 | 01 (Rd)  | 0      | 00 (ALU)  | 1        | 0       | 0        | 0      | 0    | R-Type | addu, subu 等       |
| **lw**     | 100011 | 00 (Rt)  | 1      | 01 (Mem)  | 1        | 1       | 0        | 0      | 0    | ADD    |                     |
| **sw**     | 101011 | X        | 1      | X         | 0        | 0       | 1        | 0      | 0    | ADD    |                     |
| **beq**    | 000100 | X        | 0      | X         | 0        | 0       | 0        | 1      | 0    | SUB    |                     |
| **addi**   | 001000 | 00 (Rt)  | 1      | 00 (ALU)  | 1        | 0       | 0        | 0      | 0    | ADD    |                     |
| **ori**    | 001101 | 00 (Rt)  | 1      | 00 (ALU)  | 1        | 0       | 0        | 0      | 0    | OR     |                     |
| **lui**    | 001111 | 00 (Rt)  | 1      | 00 (ALU)  | 1        | 0       | 0        | 0      | 0    | LUI    |                     |
| **j**      | 000010 | X        | X      | X         | 0        | 0       | 0        | 0      | 1    | X      |                     |
| **jal**    | 000011 | 10 ($31) | X      | 10 (PC+4) | 1        | 0       | 0        | 0      | 1    | X      | 写 PC+4 到 $ra      |
| **jr**     | 000000 | X        | X      | X         | 0        | 0       | 0        | 0      | 1    | X      | 特殊处理，跳转到 Rs |

*注：`jr` 指令属于 R-type (Opcode=0)，但在 CU 中通过检测 `func` 码 (`001000`) 识别，并置位 `jr_control` 和 `jump`，同时禁用 `regwrite`。*

## 模块实现细节

### ALU Control
ALU 控制模块接收 CU 输出的 `aluop` 和指令的 `func` 域，输出具体的 ALU 操作码 `Op`。
- 当 `aluop` 指示 R-type 时，根据 `func` 区分 `addu`, `subu` 等。
- 当 `aluop` 指示具体操作（如 OR, LUI, ADD）时，直接输出对应操作码。

### 数据通路 (SingleCycle.v)
顶层模块负责连接各个子模块，并处理下一跳 PC 的计算逻辑。PC 的更新逻辑是一个多级 MUX 结构：

1.  **Branch MUX**: 判断 `branch & zero`，选择 `PC+4` 或 `BranchTarget`。
2.  **Jump MUX**: 判断 `jump`，选择 Branch MUX 的结果或 `JumpTarget`。
3.  **JR MUX**: 判断 `jr_control`，选择 Jump MUX 的结果或 `Rs` 寄存器的值。

```verilog
assign pc_next = (jr_control) ? read_data_1 : 
                 (jump)       ? jump_target : 
                 (branch && zero) ? branch_target : pc_plus_4;
```

### 扩展功能
- **JAL 支持**: 扩展了 `RegDst` 和 `MemToReg` 信号，使其支持写入 `$31` 寄存器以及写入 `PC+4` 的值。
- **Syscall**: 在 CU 中检测 `syscall` 指令，输出 `syscall_out` 信号，在顶层模块中触发 `$finish` 结束仿真。

## 仿真与测试

### 测试环境
- **汇编器**: MARS 4.5
- **仿真器**: Vivado Simulator (XSim)
- **测试代码**: `mips1.asm` (包含基础指令测试及递归函数调用)

### 测试过程
1.  使用 MARS 将 `mips1.asm` 导出为十六进制机器码 `code.txt`。
2.  在 `im.v` 中使用 `$readmemh` 加载 `code.txt`。
3.  运行 Vivado 仿真，观察波形及控制台输出。
4.  仿真结束后，检查 Data Memory (`dm.v`) 中的内容。

### 实验结果
CPU 能够正确执行 `mips1.asm` 中的所有指令。仿真结束时，Data Memory 中的数据与 MARS 运行结果完全一致，验证了单周期 CPU 设计的正确性。
