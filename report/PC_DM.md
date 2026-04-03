# PC 与数据存储器实验报告

<div style="text-align:center">
    王艺杭<br>
    2023202316
</div>

## 实验目的
- 理解同步时序逻辑在程序计数器 (PC) 和数据存储器 (Data Memory, DM) 中的应用。
- 掌握基于 Verilog 的模块化设计方法以及存储器地址映射策略。
- 学会编写功能覆盖全面的 Testbench，验证复位、写入、读取及跳转等核心行为。

## 设计内容
### 程序计数器 `pc`
- 接口说明：
  - 输入：`reset`、`clock`、`jumpEnabled`、`jumpInput`
  - 输出：`pcValue`
- 设计要点：
  - 复位时 PC 载入常量 `RESET_PC = 32'h0000_3000`。
  - 当 `jumpEnabled` 高电平时，在时钟上升沿将 `pcValue` 更新为 `jumpInput`。
  - 其余情况 PC 顺序加 4，实现逐条取指。
- 实现文件：`pc.v`

### 数据存储器 `dm`
- 接口说明：
  - 输入：`reset`、`clock`、`address`、`writeEnabled`、`writeInput`
  - 输出：`readResult`
- 设计要点：
  - 内部定义 1024×32 位的寄存数组 `mem`，满足 4 KB 字寻址空间。
  - 使用 `address[11:2]` 作为索引，强制地址按字 (4 字节) 对齐。
  - 复位时对全部存储单元同步清零。
  - 写操作在时钟上升沿进行；读操作为组合逻辑直接输出。
- 实现文件：`dm.v`

## 测试平台设计
### `pc_tb`
- 采用任务 `check` 对 `pcValue` 与期望值进行自动比较并统计错误数。
- 覆盖场景：
  1. 上电复位加载基址。
  2. 连续顺序递增。
  3. 跳转信号持续保持时的优先级验证。
  4. 复位对跳转的覆盖与优先级检查。
  5. 复位后再次递增和跳转。
- 若无错误输出 `All pc tests passed.`。

### `dm_tb`
- 生成 10 ns 时钟，利用延时与 `@(posedge clock)` 组合触发写读流程。
- 测试步骤：
  1. 复位并验证任意地址读出 0。
  2. 向地址 `0x10`、`0xA8` 分别写入 `0xDEADBEEF`、`0x12345678`。
  3. 关闭写使能后读取上述地址并比较结果。
  4. 地址对齐测试：访问 `0x11`，确认与 `0x10` 读值一致。
  5. 再次读取 `0xA8`，确认未被其他写操作破坏。
- 日志中以 `PASSED/FAILED` 格式输出验证结论。

## 仿真结果
- `dm_tb` 终端日志：
  ```
  T=15000: Reset de-asserted
  T=16000: PASSED - Memory reset successfully. readResult = 00000000
  T=25000: Writing deadbeef to address 00000010
  T=35000: Writing 12345678 to address 000000a8
  T=45000: Write disabled. Starting read tests.
  T=56000: PASSED - Read from 00000010 correct: deadbeef
  T=66000: PASSED - Read from 000000a8 correct: 12345678
  T=76000: PASSED - Address alignment test for 00000011 correct: deadbeef
  T=86000: PASSED - Data at address 000000a8 is intact.
  T=106000: Test finished.
  ```
  
- `pc_tb` 仿真显示所有检查通过，最终打印 `All pc tests passed.`。

  ```
  [6000] PASS:              Reset loads base PC = 0x00003000
  [16000] PASS:             Sequential increment = 0x00003004
  [26000] PASS:             Sequential increment = 0x00003008
  [36000] PASS:             Sequential increment = 0x0000300c
  [46000] PASS:             Sequential increment = 0x00003010
  [56000] PASS:         Single jump takes effect = 0x12345678
  [66000] PASS: mp holds priority while asserted = 0x87654321
  [76000] PASS:  ignores jumpInput when disabled = 0x87654325
  [86000] PASS:  ignores jumpInput when disabled = 0x87654329
  [96000] PASS:  ignores jumpInput when disabled = 0x8765432d
  [106000] PASS:            Jump after increments = 0x8765433d
  [116000] PASS:             Reset overrides jump = 0x00003000
  [126000] PASS:  Post-reset sequential increment = 0x00003004
  [136000] PASS:  Post-reset sequential increment = 0x00003008
  [146000] PASS:                 Final jump check = 0x0000306c
  [156000] PASS:       Increment after final jump = 0x00003070
  All pc tests passed.
  ```

## 结果分析
- 数据存储器在复位后完全清零，写后读取与地址对齐行为符合设计预期。
- 程序计数器保证跳转优先级高于顺序递增，复位对所有状态机具备最高优先级。
- 两个 Testbench 均覆盖关键路径，能够捕获常见设计失误。
