OUTPUT_ARCH(riscv)
ENTRY(task1_start)
SECTIONS
{
    .text.task1 0x00000000 : { *(.text.task1) }
    .text.task2 0x00000400 : { *(.text.task2) }
    ASSERT(SIZEOF(.text.task1) <= 0x400, "Task 1 exceeds its ROM bank")
    ASSERT(SIZEOF(.text.task2) <= 0x400, "Task 2 exceeds its ROM bank")
}
