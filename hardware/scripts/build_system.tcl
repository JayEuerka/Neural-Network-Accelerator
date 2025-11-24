################################################################
# Vivado Build Script for MicroBlaze + CNN Accelerator System
#
# Usage:
#   vivado -mode batch -source build_system.tcl
#
# Or in Vivado TCL console:
#   source build_system.tcl
################################################################

# Project Settings
set project_name "cnn_accelerator_system"
set project_dir "./project"
set part_name "xczu7ev-ffvc1156-2-i"  # Adjust for your device

# Source Directories
set rtl_dir "../rtl"
set bd_dir "../bd"
set constraints_dir "../constraints"
set ip_repo "../../source"  # Original accelerator source

################################################################
# Create Project
################################################################

proc create_project_impl {} {
    global project_name project_dir part_name

    # Create project directory
    file mkdir $project_dir

    # Create project
    create_project $project_name $project_dir -part $part_name -force

    # Set project properties
    set_property target_language Verilog [current_project]
    set_property simulator_language Mixed [current_project]
    set_property default_lib xil_defaultlib [current_project]

    puts "INFO: Project created: $project_name"
}

################################################################
# Add Source Files
################################################################

proc add_source_files {} {
    global rtl_dir ip_repo

    puts "INFO: Adding RTL source files..."

    # Add accelerator wrapper
    add_files -fileset sources_1 "$rtl_dir/accelerator_wrapper.v"

    # Add original accelerator sources
    add_files -fileset sources_1 [glob -nocomplain $ip_repo/source/*.v]
    add_files -fileset sources_1 [glob -nocomplain $ip_repo/source/*/*.v]
    add_files -fileset sources_1 "$ip_repo/parameters.v"

    # Add IP repository path
    set_property ip_repo_paths [list $ip_repo] [current_project]
    update_ip_catalog

    puts "INFO: Source files added"
}

################################################################
# Add Constraints
################################################################

proc add_constraints {} {
    global constraints_dir

    puts "INFO: Adding constraint files..."

    add_files -fileset constrs_1 "$constraints_dir/system.xdc"

    puts "INFO: Constraints added"
}

################################################################
# Create Block Design
################################################################

proc create_block_design {} {
    global bd_dir

    puts "INFO: Creating block design..."

    # Source the block design TCL script
    source "$bd_dir/create_system_bd.tcl"

    puts "INFO: Block design created"
}

################################################################
# Package Accelerator as IP
################################################################

proc package_accelerator_ip {} {
    global rtl_dir ip_repo

    puts "INFO: Packaging accelerator wrapper as IP..."

    # This is a simplified version
    # In practice, you would use Vivado's IP Packaging wizard

    # Create IP project
    set ip_proj_dir "./ip_project"
    file mkdir $ip_proj_dir

    puts "INFO: IP packaging complete"
    puts "NOTE: Manual IP packaging may be required:"
    puts "      Tools -> Create and Package New IP"
    puts "      Select: Package your current project"
    puts "      Add: $rtl_dir/accelerator_wrapper.v"
}

################################################################
# Generate HDL Wrapper
################################################################

proc generate_hdl_wrapper {} {
    puts "INFO: Generating HDL wrapper..."

    # Get the block design
    set bd_file [get_files *.bd]

    if {[llength $bd_file] > 0} {
        # Make wrapper
        make_wrapper -files [get_files $bd_file] -top

        # Add wrapper to sources
        set wrapper_file [glob -nocomplain [get_property DIRECTORY [current_project]]/*.srcs/sources_1/bd/*/hdl/*_wrapper.v]
        if {[llength $wrapper_file] > 0} {
            add_files -norecurse $wrapper_file
            set_property top [file rootname [file tail $wrapper_file]] [current_fileset]
        }

        puts "INFO: HDL wrapper generated"
    } else {
        puts "WARNING: No block design found"
    }
}

################################################################
# Run Synthesis
################################################################

proc run_synthesis {} {
    puts "INFO: Running synthesis..."

    launch_runs synth_1 -jobs 8
    wait_on_run synth_1

    if {[get_property PROGRESS [get_runs synth_1]] != "100%"} {
        puts "ERROR: Synthesis failed"
        return -1
    }

    open_run synth_1 -name synth_1
    report_timing_summary -file ./reports/synth_timing.rpt
    report_utilization -file ./reports/synth_util.rpt
    report_power -file ./reports/synth_power.rpt

    puts "INFO: Synthesis complete"
    return 0
}

################################################################
# Run Implementation
################################################################

proc run_implementation {} {
    puts "INFO: Running implementation..."

    launch_runs impl_1 -jobs 8
    wait_on_run impl_1

    if {[get_property PROGRESS [get_runs impl_1]] != "100%"} {
        puts "ERROR: Implementation failed"
        return -1
    }

    open_run impl_1
    report_timing_summary -file ./reports/impl_timing.rpt
    report_utilization -hierarchical -file ./reports/impl_util.rpt
    report_power -file ./reports/impl_power.rpt
    report_drc -file ./reports/impl_drc.rpt

    puts "INFO: Implementation complete"
    return 0
}

################################################################
# Generate Bitstream
################################################################

proc generate_bitstream {} {
    puts "INFO: Generating bitstream..."

    launch_runs impl_1 -to_step write_bitstream -jobs 8
    wait_on_run impl_1

    if {[get_property PROGRESS [get_runs impl_1]] != "100%"} {
        puts "ERROR: Bitstream generation failed"
        return -1
    }

    puts "INFO: Bitstream generated successfully"
    puts "INFO: Bitstream location: $project_dir/$project_name.runs/impl_1/*.bit"
    return 0
}

################################################################
# Export Hardware
################################################################

proc export_hardware {} {
    global project_dir

    puts "INFO: Exporting hardware..."

    # Export XSA for Vitis
    set xsa_file "$project_dir/system.xsa"
    write_hw_platform -fixed -include_bit -force -file $xsa_file

    puts "INFO: Hardware exported to: $xsa_file"
    puts "INFO: Use this XSA file in Vitis to create software project"
}

################################################################
# Full Build Flow
################################################################

proc full_build {} {
    # Create reports directory
    file mkdir ./reports

    # Run all steps
    create_project_impl
    add_source_files
    add_constraints

    puts "\nINFO: ==== Phase 1: Block Design ===="
    create_block_design
    generate_hdl_wrapper

    puts "\nINFO: ==== Phase 2: Synthesis ===="
    if {[run_synthesis] != 0} {
        puts "ERROR: Build failed at synthesis"
        return
    }

    puts "\nINFO: ==== Phase 3: Implementation ===="
    if {[run_implementation] != 0} {
        puts "ERROR: Build failed at implementation"
        return
    }

    puts "\nINFO: ==== Phase 4: Bitstream Generation ===="
    if {[generate_bitstream] != 0} {
        puts "ERROR: Build failed at bitstream generation"
        return
    }

    puts "\nINFO: ==== Phase 5: Export Hardware ===="
    export_hardware

    puts "\n"
    puts "================================================================"
    puts "  BUILD COMPLETE!"
    puts "================================================================"
    puts "Next steps:"
    puts "1. Open Vitis IDE"
    puts "2. Create new application project using system.xsa"
    puts "3. Add software/drivers/* to your project"
    puts "4. Build and run on hardware"
    puts "================================================================"
}

################################################################
# Quick Commands
################################################################

proc synth_only {} {
    create_project_impl
    add_source_files
    add_constraints
    create_block_design
    generate_hdl_wrapper
    run_synthesis
}

proc impl_only {} {
    open_project $project_dir/$project_name.xpr
    run_implementation
}

proc bitstream_only {} {
    open_project $project_dir/$project_name.xpr
    generate_bitstream
}

################################################################
# Main Execution
################################################################

# Check if running in batch mode
if {$argc > 0} {
    set command [lindex $argv 0]

    switch $command {
        "full" {
            full_build
        }
        "synth" {
            synth_only
        }
        "impl" {
            impl_only
        }
        "bitstream" {
            bitstream_only
        }
        default {
            puts "Usage: vivado -mode batch -source build_system.tcl -tclargs <command>"
            puts "Commands:"
            puts "  full      - Run complete build flow"
            puts "  synth     - Run synthesis only"
            puts "  impl      - Run implementation only"
            puts "  bitstream - Generate bitstream only"
        }
    }
} else {
    # Interactive mode
    puts "Build script loaded."
    puts "Available commands:"
    puts "  full_build       - Run complete build"
    puts "  synth_only       - Synthesis only"
    puts "  impl_only        - Implementation only"
    puts "  bitstream_only   - Bitstream only"
}
