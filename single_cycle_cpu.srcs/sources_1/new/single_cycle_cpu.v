`timescale 1ns / 1ps

module single_cycle_cpu(
    input         clock,
    input         reset
);
    // PC 信号
    wire [31:0] pc_current;
    wire [31:0] pc_next;
    wire [31:0] pc_plus_4;

    // 指令信号
    wire [31:0] instruction;
    wire [5:0]  opcode = instruction[31:26];
    wire [4:0]  rs     = instruction[25:21];
    wire [4:0]  rt     = instruction[20:16];
    wire [4:0]  rd     = instruction[15:11];
    wire [5:0]  func   = instruction[5:0];
    wire [15:0] imm16  = instruction[15:0];
    wire [25:0] imm26  = instruction[25:0];

    // 控制信号 (来自 CU)
    wire [1:0]  regdst;
    wire        alusrc;
    wire [1:0]  memtoreg;
    wire        regwrite;
    wire        memread;
    wire        memwrite;
    wire        branch;
    wire [2:0]  cu_aluop;
    wire        jump;
    wire        jr_control;
    wire        syscall_out;

    // 寄存器堆信号
    wire [4:0]  write_register_addr;
    wire [31:0] write_data;
    wire [31:0] read_data_1;
    wire [31:0] read_data_2;

    // ALU 信号
    wire [31:0] alu_in_b;
    wire [5:0]  alu_ctrl_op;
    wire [31:0] alu_result;
    wire        alu_zero;

    // 数据存储器信号
    wire [31:0] mem_read_data;

    // 扩展与地址计算信号
    wire [31:0] sign_ext_imm;
    wire [31:0] branch_offset;
    wire [31:0] branch_target;
    wire [31:0] jump_target;
    
    // MUX 中间信号
    wire [31:0] branch_mux_result;
    wire [31:0] jump_mux_result;

    // --- PC (Program Counter) ---
    pc pc_inst (
        .reset(reset),
        .clock(clock),
        .nextpc(pc_next),
        .pcValue(pc_current)
    );

    // --- PC + 4 计算 ---
    assign pc_plus_4 = pc_current + 4;

    // --- 指令存储器 (IM) ---
    instruction_memory instruction_memory_inst (
        .address(pc_current),
        .instruction(instruction)
    );

    // --- 控制单元 (CU) ---
    control_unit control_unit_inst (
        .op(opcode),
        .func(func),          // 必须连接 func 以支持 JR 和 Syscall
        .regdst(regdst),
        .alusrc(alusrc),
        .memtoreg(memtoreg),
        .regwrite(regwrite),
        .memread(memread),
        .memwrite(memwrite),
        .branch(branch),
        .aluop(cu_aluop),
        .jump(jump),
        .jr_control(jr_control),
        .syscall_out(syscall_out)
    );

    // --- 寄存器写地址 MUX (支持 JAL 写入 $31) ---
    // 00: Rt, 01: Rd, 10: $31 (ra)
    assign write_register_addr = (regdst == 2'b10) ? 5'd31 :
                                 (regdst == 2'b01) ? rd : rt;

    // --- 寄存器写数据 MUX (支持 JAL 写入 PC+4) ---
    // 00: ALU结果, 01: 内存数据, 10: PC+4
    assign write_data = (memtoreg == 2'b10) ? pc_plus_4 :
                        (memtoreg == 2'b01) ? mem_read_data : alu_result;

    // --- 寄存器堆 (Register File) ---
    registers registers_inst (
        .reset(reset),
        .clock(clock),
        .readregister1(rs),
        .readregister2(rt),
        .regwrite(regwrite),
        .writeregister(write_register_addr),
        .writedata(write_data),
        .readdata1(read_data_1),
        .readdata2(read_data_2)
    );

    // --- 立即数符号扩展 (Sign Extension) ---
    assign sign_ext_imm = {{16{imm16[15]}}, imm16};

    // --- ALU 控制单元 ---
    alu_control alu_control_inst (
        .func(func),
        .aluop(cu_aluop),
        .Op(alu_ctrl_op)
    );

    // --- ALU 输入 B 选择 MUX ---
    assign alu_in_b = (alusrc) ? sign_ext_imm : read_data_2;

    // --- ALU ---
    alu alu_inst (
        .A(read_data_1),
        .B(alu_in_b),
        .Op(alu_ctrl_op),
        .C(alu_result),
        .zero(alu_zero)
    );

    // --- 数据存储器 (DM) ---
    data_memory data_memory_inst (
        .reset(reset),
        .clock(clock),
        .address(alu_result),
        .memread(memread),
        .memwrite(memwrite),
        .writedata(read_data_2),
        .readdata(mem_read_data)
    );

    // Branch 地址计算: PC+4 + (imm16 * 4)
    assign branch_offset = sign_ext_imm << 2;
    assign branch_target = pc_plus_4 + branch_offset;

    // Jump 地址计算: {PC+4[31:28], imm26, 00}
    assign jump_target = {pc_plus_4[31:28], imm26, 2'b00};
    
    // 1. Branch MUX
    assign branch_mux_result = (branch && alu_zero) ? branch_target : pc_plus_4;

    // 2. Jump MUX (支持 J 和 JAL)
    assign jump_mux_result = (jump) ? jump_target : branch_mux_result;

    // 3. JR MUX (优先级最高，直接取寄存器 rs 的值)
    assign pc_next = (jr_control) ? read_data_1 : jump_mux_result;
    
    always @(posedge clock) begin
        if (syscall_out) begin
            // 可以在这里添加更多逻辑来检查 $v0 的值
            // $v0 是寄存器堆的 index 2，但这里我们无法直接读取内部 array
            // 除非修改 gr 模块或在此处假设逻辑。
            // 简单起见，遇到 syscall 即停止。
            $display("-----------------------------------------");
            $display("Syscall detected at PC = %h. Simulation finished.", pc_current);
            $display("-----------------------------------------");
            $finish;
        end
    end

endmodule