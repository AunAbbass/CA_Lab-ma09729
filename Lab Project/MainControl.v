`timescale 1ns / 1ps

module MainControl (
    input wire [6:0] opcode,
    input wire [2:0] funct3,
    output reg RegWrite,
    output reg [1:0] ALUOp,
    output reg MemRead,
    output reg MemWrite,
    output reg ALUSrc,
    output reg [1:0] ALUASrc,
    output reg MemtoReg,
    output reg Branch,
    output reg Jump,
    output reg JumpRegister
);
    localparam [1:0] A_RS1 = 2'b00, A_PC = 2'b01, A_ZERO = 2'b10;

    always @(*) begin
        RegWrite = 1'b0;
        ALUOp = 2'b00; // ADD for addresses and upper immediates
        MemRead = 1'b0;
        MemWrite = 1'b0;
        ALUSrc = 1'b0;
        ALUASrc = A_RS1;
        MemtoReg = 1'b0;
        Branch = 1'b0;
        Jump = 1'b0;
        JumpRegister = 1'b0;

        case (opcode)
            7'b0110011: begin                        // Register ALU
                RegWrite = 1'b1;
                ALUOp = 2'b10;
            end
            7'b0010011: begin                        // Immediate ALU
                RegWrite = 1'b1;
                ALUSrc = 1'b1;
                ALUOp = 2'b11;
            end
            7'b0000011: begin                        // Load
                RegWrite = 1'b1;
                ALUSrc = 1'b1;
                MemRead = 1'b1;
                MemtoReg = 1'b1;
            end
            7'b0100011: begin                        // Store
                ALUSrc = 1'b1;
                MemWrite = 1'b1;
            end
            7'b1100011: begin                        // Conditional branch
                Branch = 1'b1;
                ALUOp = 2'b01;
            end
            7'b0110111: begin                        // LUI: 0 + U immediate
                RegWrite = 1'b1;
                ALUSrc = 1'b1;
                ALUASrc = A_ZERO;
            end
            7'b0010111: begin                        // AUIPC: PC + U immediate
                RegWrite = 1'b1;
                ALUSrc = 1'b1;
                ALUASrc = A_PC;
            end
            7'b1101111: begin                        // JAL: PC-relative jump
                RegWrite = 1'b1;
                Jump = 1'b1;
            end
            7'b1100111: begin                        // JALR: rs1 + I immediate
                if (funct3 == 3'b000) begin
                    RegWrite = 1'b1;
                    ALUSrc = 1'b1;
                    Jump = 1'b1;
                    JumpRegister = 1'b1;
                end
            end
            default: begin end
        endcase
    end
endmodule
