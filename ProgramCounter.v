`timescale 1ns / 1ps

module ProgramCounter (
    input wire clk,
    input wire reset,
    input wire task_select,
    input wire [31:0] pc_in,
    output reg [31:0] pc_out
);
    // Sample the selected entry point only on reset clock edges.
    always @(posedge clk) begin
        if (reset)
            pc_out <= task_select ? 32'h00000400 : 32'h00000000;
        else
            pc_out <= pc_in;
    end
endmodule
