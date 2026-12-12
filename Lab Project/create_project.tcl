# Run in Vivado to recreate the project from the source tree.
set project_dir [file dirname [file normalize [info script]]]
set project_file [file join $project_dir course_project.xpr]
if {[file exists $project_file]} {
    open_project $project_file
} else {
    create_project course_project $project_dir -part xc7a35tcpg236-1
    add_files [glob -directory [file join $project_dir src] *.v]
    set rom [file join $project_dir programs course_project.mem]
    add_files [list $rom]
    set_property file_type {Memory Initialization Files} [get_files $rom]
    add_files -fileset constrs_1 [glob -directory [file join $project_dir constraints] *.xdc]
    add_files -fileset sim_1 [glob -directory [file join $project_dir sim] *.sv]
    set_property top Basys3Top [get_filesets sources_1]
    set_property top CourseProject_tb [get_filesets sim_1]
    set_property xsim.simulate.runtime all [get_filesets sim_1]
    update_compile_order -fileset sources_1
    update_compile_order -fileset sim_1
}
