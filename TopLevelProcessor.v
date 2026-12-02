`timescale 1ns / 1ps

module TopLevelProcessor (
    input wire clk,
    input wire reset,
    input wire [15:0] switches_in,
    output wire [15:0] leds_out
);
    wire [31:0] pc_current, pc_next, pc_plus4, pc_branch, pc_conditional;
    wire [31:0] instruction, imm_ext, rd1, rd2, alu_operand_b, alu_result;
    wire [31:0] read_data, result_or_memory, write_back_data;
    reg [31:0] alu_operand_a;
    wire [6:0] opcode = instruction[6:0];
    wire [2:0] funct3 = instruction[14:12];
    wire [3:0] alu_ctrl;
    wire [1:0] alu_op, alu_a_src;
    wire reg_write, mem_read, mem_write, alu_src, mem_to_reg, branch;
    wire alu_zero, pcsrc_sel, jump, jump_register;
    wire read_enable, write_enable, byte_unsigned;

    ProgramCounter PC_Inst (
        .clk(clk), .reset(reset), .task_select(switches_in[15]),
        .pc_in(pc_next), .pc_out(pc_current)
    );
    pcAdder PC_Add4 (.reset(reset), .pc_out(pc_current), .next_pc(pc_plus4));
    instructionMemory IM_Inst (.reset(reset), .instAddress(pc_current), .instruction(instruction));

    MainControl Control (
        .opcode(opcode), .funct3(funct3), .RegWrite(reg_write), .ALUOp(alu_op),
        .MemRead(mem_read), .MemWrite(mem_write), .ALUSrc(alu_src), .ALUASrc(alu_a_src),
        .MemtoReg(mem_to_reg), .Branch(branch), .Jump(jump), .JumpRegister(jump_register)
    );
    ALUControlUnit ALU_Control (
        .ALUOp(alu_op), .funct3(funct3), .funct7(instruction[31:25]), .ALUControl(alu_ctrl)
    );
    RegisterFile RegFile (
        .clk(clk), .rst(reset), .RegWrite(reg_write && (!mem_read || read_enable)),
        .RegRead(1'b1), .rs1(instruction[19:15]), .rs2(instruction[24:20]),
        .rd(instruction[11:7]), .wd(write_back_data), .rd1(rd1), .rd2(rd2)
    );
    immGen Imm_Gen_Inst (.reset(reset), .instruction(instruction), .imm_ext(imm_ext));

    always @(*) begin
        case (alu_a_src)
            2'b01: alu_operand_a = pc_current;
            2'b10: alu_operand_a = 32'b0;
            default: alu_operand_a = rd1;
        endcase
    end
    mux2 ALU_Mux (.reset(reset), .d0(rd2), .d1(imm_ext), .sel(alu_src), .out(alu_operand_b));
    ALU ALU_Inst (
        .A(alu_operand_a), .B(alu_operand_b), .ALUControl(alu_ctrl),
        .ALUResult(alu_result), .Zero(alu_zero)
    );

    LoadStoreControl Memory_Control (
        .mem_read(mem_read), .mem_write(mem_write), .funct3(funct3),
        .address_low(alu_result[1:0]), .read_enable(read_enable),
        .write_enable(write_enable), .byte_unsigned(byte_unsigned)
    );
    addressDecoder MMIO_System (
        .clk(clk), .rst(reset), .address(alu_result), .readEnable(read_enable),
        .writeEnable(write_enable), .byteUnsigned(byte_unsigned), .writeData(rd2),
        .switches_in(switches_in), .readData(read_data), .leds_out(leds_out)
    );
    mux2 WB_Mux (
        .reset(reset), .d0(alu_result), .d1(read_data), .sel(mem_to_reg), .out(result_or_memory)
    );
    assign write_back_data = jump ? pc_plus4 : result_or_memory;

    branchAdder Br_Add (.reset(reset), .pc_out(pc_current), .imm_ext(imm_ext), .br_pc(pc_branch));
    BranchControl Branch_Control (.Branch(branch), .funct3(funct3), .A(rd1), .B(rd2), .PCSrc(pcsrc_sel));
    mux2 PC_Mux (.reset(reset), .d0(pc_plus4), .d1(pc_branch), .sel(pcsrc_sel), .out(pc_conditional));

    // Relative jumps share the branch target adder. JALR clears target bit 0.
    wire [31:0] jump_target = jump_register ? {alu_result[31:1], 1'b0} : pc_branch;
    assign pc_next = jump ? jump_target : pc_conditional;
endmodule
