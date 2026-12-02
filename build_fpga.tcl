# From a Vivado command prompt: vivado -mode batch -source build_fpga.tcl
set project_dir [file dirname [file normalize [info script]]]
source [file join $project_dir create_project.tcl]
set results_dir [file join $project_dir results]
file mkdir $results_dir

reset_run synth_1
launch_runs synth_1 -jobs 2
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] ne "100%"} { error "Synthesis failed" }
open_run synth_1
report_utilization -file [file join $results_dir utilization_synth.rpt]
close_design

launch_runs impl_1 -to_step write_bitstream -jobs 2
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} { error "Implementation failed" }
open_run impl_1
report_utilization -file [file join $results_dir utilization_implemented.rpt]
report_timing_summary -delay_type min_max -report_unconstrained -file [file join $results_dir timing_implemented.rpt]
report_clocks -file [file join $results_dir clocks.rpt]
report_drc -file [file join $results_dir drc.rpt]
file copy -force [file join [get_property DIRECTORY [get_runs impl_1]] Basys3Top.bit] [file join $results_dir Basys3Top.bit]
close_project
