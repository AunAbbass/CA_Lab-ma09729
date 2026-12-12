# XSim batch script for the CourseProject_tb simulation snapshot.
open_vcd course_project.vcd
set signals [list task1_reset task1_switches task1_leds task1_verified \
    first_display_cycles second_display_cycles \
    task2_clk task2_reset task2_leds task2_verified \
    committed_pc committed_instruction committed_value \
    lui_verified auipc_verified lbu_verified frame_verified return_verified \
    last_lui_value last_auipc_value last_lbu_value sp ra s0 a0 saved_ra saved_s0 stack_data]
foreach signal $signals {
    log_vcd /CourseProject_tb/$signal
}
run all
close_vcd
quit
