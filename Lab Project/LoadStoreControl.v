`timescale 1ns / 1ps

module LoadStoreControl (
    input wire mem_read,
    input wire mem_write,
    input wire [2:0] funct3,
    input wire [1:0] address_low,
    output wire read_enable,
    output wire write_enable,
    output wire byte_unsigned
);
    wire aligned_word = (funct3 == 3'b010) && (address_low == 2'b00);
    assign byte_unsigned = mem_read && (funct3 == 3'b100); // LBU
    assign read_enable = (mem_read && aligned_word) || byte_unsigned;
    assign write_enable = mem_write && aligned_word;
endmodule
