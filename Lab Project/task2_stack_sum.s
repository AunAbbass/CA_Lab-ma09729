# Task 2. Self-check three added instructions and sum 1 through 5.
.option norvc
.option norelax
.section .text.task2,"ax",@progbits
.globl task2_start
task2_start:
    addi sp, zero, 0x100
    addi s0, zero, 0x35a      # caller's saved-register sentinel
    lui  t0, 0x12345          # expect 0x12345000
    addi t1, zero, 0x123
    slli t1, t1, 8
    ori  t1, t1, 0x45
    slli t1, t1, 12
    bne  t0, t1, failed
auipc_test:
    auipc t0, 1               # expect its own PC plus 0x1000
    jal  t1, pc_check         # link value is AUIPC's PC plus 8
pc_check:
    addi t1, t1, -8
    addi t2, zero, 1
    slli t2, t2, 12
    add  t1, t1, t2
    bne  t0, t1, failed
    addi a0, zero, 5
    jal  ra, sum_checked
after_sum:
    addi t0, zero, 15
    bne  a0, t0, failed
    addi t0, zero, 0x100
    bne  sp, t0, failed
    addi t0, zero, 0x35a
    bne  s0, t0, failed
    jal  zero, display
failed:
    addi a0, zero, 0xde
    slli a0, a0, 8
    ori  a0, a0, 0xad         # LED failure signature: 0xDEAD
display:
    sw   a0, 0x100(zero)      # LED success signature: 0x000F
hold:
    jal  zero, hold

sum_checked:
    addi sp, sp, -16
    sw   ra, 12(sp)
    sw   s0, 8(sp)
    addi t0, zero, -128
    slli t0, t0, 8
    sw   t0, 0(sp)            # 0xFFFF8000, byte lane 1 is 0x80
    lbu  s0, 1(sp)            # expect 0x00000080
    addi t1, zero, 128
    bne  s0, t1, bad_byte
    jal  ra, sum_to_n         # replaces ra while the caller's link stays on stack
    jal  zero, restore
bad_byte:
    addi a0, zero, -1
restore:
    lw   s0, 8(sp)
    lw   ra, 12(sp)
    addi sp, sp, 16
    jalr zero, 0(ra)

sum_to_n:
    addi t0, a0, 0
    addi a0, zero, 0
sum_loop:
    add  a0, a0, t0
    addi t0, t0, -1
    bne  t0, zero, sum_loop
    jalr zero, 0(ra)
