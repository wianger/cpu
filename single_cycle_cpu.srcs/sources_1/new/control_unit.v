`timescale 1ns / 1ps

module control_unit(
    input  [5:0] op,   
    input  [5:0] func,  
    output reg [1:0] regdst,
    output reg       alusrc, 
    output reg [1:0] memtoreg, 
    output reg       regwrite,
    output reg       memread,  
    output reg       memwrite, 
    output reg       branch,   
    output reg [2:0] aluop,    
    output reg       jump,     
    output reg       jr_control,
    output reg       syscall_out
);
    localparam OP_R_TYPE = 6'b000000;
    localparam OP_J      = 6'b000010;
    localparam OP_JAL    = 6'b000011;
    localparam OP_BEQ    = 6'b000100;
    localparam OP_ADDI   = 6'b001000;
    localparam OP_ORI    = 6'b001101;
    localparam OP_LUI    = 6'b001111;
    localparam OP_LW     = 6'b100011;
    localparam OP_SW     = 6'b101011;

    localparam FUNC_JR   = 6'b001000;
    localparam FUNC_SYSCALL = 6'b001100;

    localparam ALUOP_ADD  = 3'b000; 
    localparam ALUOP_SUB  = 3'b001; 
    localparam ALUOP_R    = 3'b010; 
    localparam ALUOP_OR   = 3'b011; 
    localparam ALUOP_LUI  = 3'b100; 

    always @(*) begin
        regdst     <= 2'b00;
        alusrc     <= 1'b0;
        memtoreg   <= 2'b00;
        regwrite   <= 1'b0;
        memread    <= 1'b0;
        memwrite   <= 1'b0;
        branch     <= 1'b0;
        aluop      <= 3'b000;
        jump       <= 1'b0;
        jr_control <= 1'b0;
        syscall_out<= 1'b0;

        case (op)
            OP_R_TYPE: begin
                if (func == FUNC_SYSCALL) begin
                    syscall_out <= 1'b1;
                end else if (func == FUNC_JR) begin
                    jr_control <= 1'b1;
                    jump       <= 1'b1; 
                    regwrite   <= 1'b0;
                end else begin
                    regdst   <= 2'b01; 
                    regwrite <= 1'b1;
                    aluop    <= ALUOP_R;
                end
            end

            OP_LW: begin
                alusrc   <= 1'b1;
                memtoreg <= 2'b01; 
                regwrite <= 1'b1;
                memread  <= 1'b1;
                aluop    <= ALUOP_ADD;
            end

            OP_SW: begin
                alusrc   <= 1'b1;
                memwrite <= 1'b1;
                aluop    <= ALUOP_ADD;
            end

            OP_BEQ: begin
                branch   <= 1'b1;
                aluop    <= ALUOP_SUB;
            end

            OP_ADDI: begin
                alusrc   <= 1'b1;
                regwrite <= 1'b1;
                regdst   <= 2'b00; 
                aluop    <= ALUOP_ADD;
            end

            OP_ORI: begin
                alusrc   <= 1'b1;
                regwrite <= 1'b1;
                regdst   <= 2'b00; 
                aluop    <= ALUOP_OR; 
            end

            OP_LUI: begin
                alusrc   <= 1'b1;
                regwrite <= 1'b1;
                regdst   <= 2'b00; 
                aluop    <= ALUOP_LUI; 
            end

            OP_J: begin
                jump     <= 1'b1;
            end

            OP_JAL: begin
                jump     <= 1'b1;
                regwrite <= 1'b1;
                regdst   <= 2'b10; 
                memtoreg <= 2'b10; 
            end

            default: begin
            end
        endcase
    end
endmodule