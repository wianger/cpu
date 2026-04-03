`timescale 1ns / 1ps

module alu_control(
    input  [5:0] func, 
    input  [2:0] aluop, 
    output reg [5:0] Op 
);
    localparam ALU_SLL  = 6'b000000;
    localparam ALU_SRL  = 6'b000010;
    localparam ALU_SRA  = 6'b000011;
    localparam ALU_ADD  = 6'b100000;
    localparam ALU_ADDU = 6'b100001;
    localparam ALU_SUB  = 6'b100010;
    localparam ALU_SUBU = 6'b100011;
    localparam ALU_AND  = 6'b100100;
    localparam ALU_OR   = 6'b100101;
    localparam ALU_XOR  = 6'b100110;
    localparam ALU_NOR  = 6'b100111;
    localparam ALU_LUI  = 6'b101000;

    localparam FUNC_SLL  = 6'b000000;
    localparam FUNC_SRL  = 6'b000010;
    localparam FUNC_SRA  = 6'b000011;
    localparam FUNC_ADD  = 6'b100000;
    localparam FUNC_ADDU = 6'b100001;
    localparam FUNC_SUB  = 6'b100010;
    localparam FUNC_SUBU = 6'b100011;
    localparam FUNC_AND  = 6'b100100;
    localparam FUNC_OR   = 6'b100101;
    localparam FUNC_XOR  = 6'b100110;
    localparam FUNC_NOR  = 6'b100111;

    always @(*) begin
        Op = ALU_ADD; 

        case (aluop)
            3'b000: Op = ALU_ADD; 
            3'b001: Op = ALU_SUB; 
            3'b011: Op = ALU_OR;  
            3'b100: Op = ALU_LUI; 

            3'b010: begin
                case (func)
                    FUNC_ADD:  Op = ALU_ADD;
                    FUNC_ADDU: Op = ALU_ADDU;
                    FUNC_SUB:  Op = ALU_SUB;
                    FUNC_SUBU: Op = ALU_SUBU;
                    FUNC_AND:  Op = ALU_AND;
                    FUNC_OR:   Op = ALU_OR;
                    FUNC_XOR:  Op = ALU_XOR;
                    FUNC_NOR:  Op = ALU_NOR;
                    FUNC_SLL:  Op = ALU_SLL;
                    FUNC_SRL:  Op = ALU_SRL;
                    FUNC_SRA:  Op = ALU_SRA;
                    default:   Op = ALU_ADD;
                endcase
            end
            
            default: Op = ALU_ADD;
        endcase
    end
endmodule