`timescale 1 ns / 1 ps

module CourseProject_tb;
    localparam logic [15:0] TASK2_SUCCESS = 16'h000f;
    localparam logic [15:0] TASK2_FAILURE = 16'hdead;
    localparam integer DELAY_ITERATIONS = 250000;

    logic task1_clk = 0;
    logic task1_reset = 1;
    logic [15:0] task1_switches = 0;
    wire [15:0] task1_leds;
    integer task1_cycles = 0;
    integer first_display_cycles = 0;
    integer second_display_cycles = 0;
    logic task1_verified = 0;

    logic task2_clk = 0;
    logic task2_reset = 1;
    logic [15:0] task2_switches = 16'h8000;
    wire [15:0] task2_leds;
    logic task2_verified = 0;
    logic lui_verified = 0;
    logic auipc_verified = 0;
    logic lbu_verified = 0;
    logic frame_verified = 0;
    logic return_verified = 0;
    integer call_count = 0;
    integer return_count = 0;
    integer task2_register_checks = 0;
    logic [31:0] committed_pc = 0;
    logic [31:0] committed_instruction = 0;
    logic [31:0] committed_value = 0;
    logic [31:0] last_lui_value = 0;
    logic [31:0] last_auipc_value = 0;
    logic [31:0] last_lbu_value = 0;

    TopLevelProcessor task1(.clk(task1_clk), .reset(task1_reset),
        .switches_in(task1_switches), .leds_out(task1_leds));
    TopLevelProcessor task2(.clk(task2_clk), .reset(task2_reset),
        .switches_in(task2_switches), .leds_out(task2_leds));

    wire [31:0] sp = task2.RegFile.registers[2];
    wire [31:0] ra = task2.RegFile.registers[1];
    wire [31:0] s0 = task2.RegFile.registers[8];
    wire [31:0] a0 = task2.RegFile.registers[10];
    wire [31:0] saved_ra = task2.MMIO_System.dm_inst.mem[63];
    wire [31:0] saved_s0 = task2.MMIO_System.dm_inst.mem[62];
    wire [31:0] stack_data = task2.MMIO_System.dm_inst.mem[60];

    // Match the 1 MHz processor clock. Stop tracing Task 2 after its result.
    always #500 task1_clk = ~task1_clk;
    initial begin
        while (!task2_verified) #500 task2_clk = ~task2_clk;
    end
    always @(posedge task1_clk) begin
        if (!task1_reset) task1_cycles <= task1_cycles + 1;
    end

    task automatic check(input logic condition, input string label);
        if (condition !== 1'b1) $fatal(1, "%s at %0t", label, $time);
    endtask

    task automatic await_display(input logic [15:0] value, input integer limit);
        integer waited;
        waited = 0;
        while (task1_leds !== value && waited < limit) begin
            @(posedge task1_clk);
            #1;
            waited++;
        end
        if (task1_leds !== value)
            $fatal(1, "Task 1 expected LEDs %h, got %h after %0d cycles",
                   value, task1_leds, waited);
    endtask

    initial begin : run_task1
        integer displayed_two;
        integer displayed_one;

        repeat (2) @(negedge task1_clk);
        check(task1.pc_current == 0, "Task 1 boot address");
        check(task1_leds == 0, "Task 1 reset clears LEDs");
        task1_reset = 0;
        repeat (30) @(negedge task1_clk);
        check(task1_leds == 0, "Idle with all switches off");

        // Confirm the boot selector is ignored after reset and is not counted.
        task1_switches = 16'h8002;
        await_display(16'h0002, 120);
        displayed_two = task1_cycles;
        await_display(16'h0001, 2 * DELAY_ITERATIONS + 40);
        displayed_one = task1_cycles;
        first_display_cycles = displayed_one - displayed_two;
        check(first_display_cycles >= 2 * DELAY_ITERATIONS &&
              first_display_cycles <= 2 * DELAY_ITERATIONS + 20,
              "The first countdown value is held by the assembly delay");

        await_display(16'h0000, 2 * DELAY_ITERATIONS + 40);
        second_display_cycles = task1_cycles - displayed_one;
        check(second_display_cycles >= 2 * DELAY_ITERATIONS &&
              second_display_cycles <= 2 * DELAY_ITERATIONS + 20,
              "The final countdown value is held by the assembly delay");
        repeat (25) begin
            @(negedge task1_clk);
            check(task1_leds == 0, "Held switches do not restart countdown");
        end

        task1_switches = 16'h8000;
        repeat (20) @(negedge task1_clk);
        check(task1_leds == 0, "Mode bit alone is not a count");
        task1_switches = 16'h8003;
        await_display(16'h0003, 120);
        check(task1.RegFile.registers[2] == 32'hf0, "Task 1 countdown frame");
        task1_verified = 1;
        $display("PASS Task 1: idle, 2 -> 1 -> 0, hold and rearm; measured delays %0d and %0d CPU cycles",
                 first_display_cycles, second_display_cycles);
    end

    initial begin : run_task2
        integer cycles;
        repeat (2) @(negedge task2_clk);
        check(task2.pc_current == 32'h400, "Task 2 boot address");
        check(task2_leds == 0, "Task 2 reset clears LEDs");
        task2_reset = 0;
        cycles = 0;
        while (task2_leds !== TASK2_SUCCESS && cycles < 250) begin
            @(negedge task2_clk);
            check(task2_leds !== TASK2_FAILURE, "Task 2 software self-check failed");
            cycles++;
        end

        check(task2_leds == TASK2_SUCCESS, "Task 2 expected LED result");
        check(lui_verified && auipc_verified && lbu_verified, "All three extensions executed");
        check(frame_verified && return_verified, "Task 2 stack frame and return verified");
        check(call_count >= 2 && return_count >= 2, "Task 2 uses nested calls and returns");
        check(sp == 32'h100, "Task 2 restores stack pointer");
        check(s0 == 32'h35a, "Task 2 restores callee-saved s0");
        check(a0 == 32'd15, "Task 2 returns sum 1 through 5");
        check(saved_s0 == 32'h35a, "Task 2 saves s0 to RAM at 0xF8");
        check(saved_ra >= 32'h404 && saved_ra < 32'h800,
              "Task 2 saves return address to RAM at 0xFC");
        check(stack_data == 32'hffff8000, "Task 2 writes the byte test word to stack RAM");
        task2_verified = 1;
        $display("PASS Task 2a/2b simulation: LUI/AUIPC/LBU, %0d calls, %0d returns, %0d checked writebacks; LED=%h",
                 call_count, return_count, task2_register_checks, task2_leds);
    end

    // Check committed architectural values at the first edge after each decode.
    always @(posedge task2_clk) begin : score_task2
        logic [31:0] old_pc;
        logic [31:0] insn;
        logic [31:0] expected;
        logic [31:0] effective_address;
        logic [31:0] target;
        logic [4:0] rd;
        logic [4:0] rs1;
        if (!task2_reset && !task2_verified) begin
            old_pc = task2.pc_current;
            insn = task2.instruction;
            rd = insn[11:7];
            rs1 = insn[19:15];
            committed_pc = old_pc;
            committed_instruction = insn;
            committed_value = task2.write_back_data;
            case (insn[6:0])
                7'h37: begin
                    expected = {insn[31:12], 12'b0};
                    #1;
                    check(task2.RegFile.registers[rd] == expected, "LUI shifted immediate");
                    last_lui_value = expected;
                    lui_verified = 1;
                    task2_register_checks++;
                end
                7'h17: begin
                    expected = old_pc + {insn[31:12], 12'b0};
                    #1;
                    check(insn[31:12] != 0, "AUIPC tested with nonzero upper immediate");
                    check(task2.RegFile.registers[rd] == expected, "AUIPC uses the current PC");
                    last_auipc_value = expected;
                    auipc_verified = 1;
                    task2_register_checks++;
                end
                7'h03: if (insn[14:12] == 3'b100) begin
                    effective_address = task2.RegFile.registers[rs1] + {{20{insn[31]}}, insn[31:20]};
                    #1;
                    check(effective_address == 32'hf1, "LBU accesses byte lane 1 at SP+1");
                    check(task2.RegFile.registers[rd] == 32'h80, "LBU zero extends byte 0x80");
                    last_lbu_value = task2.RegFile.registers[rd];
                    lbu_verified = 1;
                    task2_register_checks++;
                end
                7'h6f: if (rd == 1) begin
                    target = old_pc + {{12{insn[31]}}, insn[19:12], insn[20], insn[30:21], 1'b0};
                    #1;
                    check(task2.pc_current == target && ra == old_pc + 4, "JAL jump and link");
                    call_count++;
                    task2_register_checks++;
                end
                7'h67: if (rd == 0 && rs1 == 1) begin
                    target = ra & 32'hfffffffe;
                    #1;
                    check(task2.pc_current == target, "JALR returns through ra");
                    return_count++;
                    if (sp == 32'h100 && s0 == 32'h35a) return_verified = 1;
                end
                default: begin end
            endcase
            if (sp == 32'hf0 && saved_s0 == 32'h35a &&
                saved_ra >= 32'h404 && saved_ra < 32'h800)
                frame_verified = 1;
        end
    end

    initial begin
        wait (task1_verified && task2_verified);
        $display("PASS CourseProject_tb");
        $finish;
    end
    initial begin
        #1100000000;
        $fatal(1, "CourseProject_tb timed out");
    end
endmodule
