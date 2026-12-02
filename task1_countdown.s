# Lab 10 countdown FSM ported to the integrated Basys 3 processor.
# The ROM bank is selected at reset with SW15=0.
.option norvc
.option norelax
.section .text.task1,"ax",@progbits
.globl task1_start
task1_start:
    addi sp, zero, 0x100     # top of 256-byte stack RAM
    addi s0, zero, 0x200     # switch MMIO
    addi s1, zero, 0x100     # LED MMIO
    sw   zero, 0(s1)

wait_loop:
    lw   t0, 0(s0)
    slli t0, t0, 17          # remove the bank select bit (SW15)
    srli t0, t0, 17
    beq  t0, zero, wait_loop
    addi a0, t0, 0
    jal  ra, countdown_sub

wait_clear:
    lw   t0, 0(s0)
    slli t0, t0, 17
    srli t0, t0, 17
    bne  t0, zero, wait_clear
    jal  zero, wait_loop

countdown_sub:
    addi sp, sp, -16
    sw   ra, 12(sp)
    sw   s2, 8(sp)
    addi s2, a0, 0

count_loop:
    sw   s2, 0(s1)
    addi t1, zero, 1953
    slli t1, t1, 7
    addi t1, t1, 16          # 250,000 iterations x 2 cycles at 1 MHz
delay_loop:
    addi t1, t1, -1
    bne  t1, zero, delay_loop
    addi s2, s2, -1
    bne  s2, zero, count_loop

    sw   zero, 0(s1)
    lw   s2, 8(sp)
    lw   ra, 12(sp)
    addi sp, sp, 16
    jalr zero, 0(ra)
