`timescale 1ns / 1ps

module data_memory(
    input           reset,
    input           clock,
    input  [31:0]   address,
    input           memread,
    input           memwrite,
    input  [31:0]   writedata,
    output [31:0]   readdata
);
    // Increase memory to 16KB (4096 words) to avoid aliasing with the large loop
    reg [31:0] memory [0:4095];

    integer i;
    always @(posedge clock) begin
        if (reset) begin
            for (i = 0; i < 4096; i = i + 1) begin
                memory[i] <= 32'b0;
            end
        end else if (memwrite) begin
            // Use bits [13:2] for 4096 words
            memory[address[13:2]] <= writedata;
        end
    end

    assign readdata = (memread) ? memory[address[13:2]] : 32'b0;
endmodule
