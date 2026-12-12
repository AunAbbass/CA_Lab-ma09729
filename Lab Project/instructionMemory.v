`timescale 1ns / 1ps

module instructionMemory (
    input wire reset,
    input wire [31:0] instAddress,
    output wire [31:0] instruction
);
    localparam [31:0] NOP = 32'h00000013;
    reg [31:0] rom [0:511];

    initial $readmemh("course_project.mem", rom);

    wire valid_address = instAddress[31:11] == 21'b0 && instAddress[1:0] == 2'b0;
    assign instruction = (!reset && valid_address) ? rom[instAddress[10:2]] : NOP;
endmodule
