#
# create.tcl:  tcl-based vivado project creation for PACMAN
#

# Set the reference directory for source file relative paths (by default the value is script directory path)
set origin_dir [file normalize [file join [file dirname [info script]] ..]]
set firmware_root [file dirname $origin_dir]

if {[llength $argv] > 2} {
    error "Usage: create.tcl -tclargs ?hw1v4|hw1v5|hw1v6? ?project_dir?"
}

set hw_version hw1v6
if {[llength $argv] >= 1} {
    set hw_version [lindex $argv 0]
}
if {$hw_version ni {hw1v4 hw1v5 hw1v6}} {
    error "Unsupported hardware revision: $hw_version"
}
puts "INFO:  creating PACMAN project for hardware version: $hw_version"

# Set the project name
set proj_name "pacman-fw"

# Create project
set project_dir [file join $origin_dir $proj_name]
if {[llength $argv] == 2} {
    set project_dir [file normalize [lindex $argv 1]]
} elseif {$hw_version eq "hw1v6"} {
    set project_dir [file join $origin_dir ${proj_name}-${hw_version}]
}
create_project $proj_name $project_dir -part xc7z020clg484-1

# Set the directory path for the new project
set proj_dir [get_property directory [current_project]]

# Set project properties
set obj [current_project]
set_property -name "default_lib" -value "xil_defaultlib" -objects $obj
set_property -name "enable_vhdl_2008" -value "1" -objects $obj
set_property -name "ip_cache_permissions" -value "read write" -objects $obj
set_property -name "ip_output_repo" -value "$proj_dir/$proj_name.cache/ip" -objects $obj
set_property -name "mem.enable_memory_map_generation" -value "1" -objects $obj
set_property -name "sim.central_dir" -value "$proj_dir/${proj_name}.ip_user_files" -objects $obj
set_property -name "sim.ip.auto_export_scripts" -value "1" -objects $obj
set_property -name "simulator_language" -value "Mixed" -objects $obj
#set_property -name "source_mgmt_mode" -value "DisplayOnly" -objects $obj
set_property -name "source_mgmt_mode" -value "All" -objects $obj
set_property -name "target_language" -value "VHDL" -objects $obj
set_property -name "xpm_libraries" -value "XPM_CDC XPM_MEMORY" -objects $obj

# Create 'sources_1' fileset (if not found)
if {[string equal [get_filesets -quiet sources_1] ""]} {
  create_fileset -srcset sources_1
}

# Create the txfifo IP:
source $origin_dir/tcl/regbus.tcl

# Set IP repository paths
set obj [get_filesets sources_1]
if { $obj != {} } {
   set_property "ip_repo_paths" "[file normalize "$origin_dir/ip_repo"] [file normalize "$origin_dir/gen/ip"]" $obj

   # Rebuild user ip_repo's index before adding any source files
   update_ip_catalog -rebuild
}

# Set 'sources_1' fileset object
set obj [get_filesets sources_1]
# add all vhd files in src/hdl to project:
set files {}
if {$hw_version eq "hw1v6"} {
    source [file join $origin_dir tcl hw1v6_sources.tcl]
    set files $rtl_sources
    import_files -norecurse -fileset sources_1 [file join $origin_dir src ip hw1v6 dcsk_mod_fifo.xci]
    set_property generate_synth_checkpoint false [get_files dcsk_mod_fifo.xci]
} else {
    set files [glob $origin_dir/src/hdl/*.vhd $origin_dir/src/hdl/$hw_version/*.vhd]
}
puts "HDL files:  $files"
add_files -norecurse -fileset sources_1 $files

source $origin_dir/tcl/version_info.tcl
add_files -fileset sources_1 $outfile


# Set 'sources_1' fileset properties
set obj [get_filesets sources_1]
set_property -name "top" -value "zsys_wrapper" -objects $obj

set bd_dir [file join $origin_dir src bd $hw_version]
if {$hw_version eq "hw1v6"} {
    foreach design {pdts_ip zsys} {
        import_files -norecurse -fileset sources_1 [file join $bd_dir ${design}.bd]
        open_bd_design [get_files ${design}.bd]
        validate_bd_design
        save_bd_design
        close_bd_design [current_bd_design]
    }
} else {
    source [file join $bd_dir zsys.tcl]
}

make_wrapper -files [get_files zsys.bd] -top -import

# Create 'constrs_1' fileset (if not found)
if {[string equal [get_filesets -quiet constrs_1] ""]} {
  create_fileset -constrset constrs_1
}
set obj [get_filesets constrs_1]
set files {}
set files [glob $origin_dir/src/constraints/*.xdc $origin_dir/src/constraints/$hw_version/*.xdc]
puts "Constraint files:  $files"
add_files -norecurse -fileset $obj $files

set file_obj [get_files -of_objects [get_filesets constrs_1]]
set_property -name "file_type" -value "XDC" -objects $file_obj

# Create 'sim_1' fileset (if not found)
if {[string equal [get_filesets -quiet sim_1] ""]} {
  create_fileset -simset sim_1
}

if {$hw_version eq "hw1v6"} {
    set_property top zsys_wrapper [get_filesets sources_1]
    set_property target_constrs_file [get_files pacman_timing.xdc] [get_filesets constrs_1]
    update_compile_order -fileset sources_1
}
