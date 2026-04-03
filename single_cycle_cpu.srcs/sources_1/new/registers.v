`timescale 1ns / 1ps

module registers(
    input           reset,
    input           clock,
    input  [4:0]    readregister1,
    input  [4:0]    readregister2,
    input           regwrite,
    input  [4:0]    writeregister,
    input  [31:0]   writedata,
    output [31:0]   readdata1,
    output [31:0]   readdata2
);
    reg [31:0] registers [0:31];
    integer i;
    always @(posedge clock) begin
        if (reset) begin
            for (i = 0; i < 32; i = i + 1) begin
                registers[i] <= 32'b0;
            end
        end else if (regwrite && writeregister != 0) begin
            registers[writeregister] <= writedata;
        end
    end

    assign readdata1 = registers[readregister1];
    assign readdata2 = registers[readregister2];
endmodule