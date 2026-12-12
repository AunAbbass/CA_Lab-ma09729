`timescale 1ns / 1ps

module immGen (
    input wire reset,
    input wire [31:0] instruction,
    output reg [31:0] imm_ext
);
    always @(*) begin
        imm_ext = 32'b0;
        if (!reset) begin
            case (instruction[6:0])
                // ALU-immediate, load (including LBU), and JALR use I format.
                7'b0010011, 7'b0000011, 7'b1100111:
                    imm_ext = {{20{instruction[31]}}, instruction[31:20]};
                7'b0100011:
                    imm_ext = {{20{instruction[31]}}, instruction[31:25], instruction[11:7]};
                // Relative branch and JAL offsets use halfwords here.
                // The shared target adder restores the implicit low zero bit.
                7'b1100011:
                    imm_ext = {{20{instruction[31]}}, instruction[31],
                               instruction[7], instruction[30:25], instruction[11:8]};
                7'b1101111:
                    imm_ext = {{12{instruction[31]}}, instruction[31],
                               instruction[19:12], instruction[20], instruction[30:21]};
                // LUI and AUIPC use the instruction's upper 20 bits.
                7'b0110111, 7'b0010111:
                    imm_ext = {instruction[31:12], 12'b0};
                default: imm_ext = 32'b0;
            endcase
        end
    end
endmodule
