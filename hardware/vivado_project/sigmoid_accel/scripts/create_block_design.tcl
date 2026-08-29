# Build PYNQ-Z2 block design, implement, export overlay/design.{bit,hwh}
# Vivado 2025.2 — C:/AMDDesignTools/2025.2/Vivado/bin/vivado.bat

set root      {C:/Work/Projects/AI Hardware Accelerator Sub-block}
set proj_dir  [file join $root hardware/vivado_project/sigmoid_accel]
set ip_repo   [file join $root hardware/ip_repo]
set overlay   [file join $root overlay]
set xpr       [file join $proj_dir sigmoid_accel.xpr]
set xml       [file join $ip_repo sigmoid_pwl_axi/component.xml]

proc require {obj msg} {
  if {$obj eq "" || [llength $obj] == 0} {
    error $msg
  }
}

puts "===== Cleaning IP file groups (keep only files under ip_repo) ====="
ipx::open_core $xml
set core [ipx::current_core]
foreach gname {xilinx_anylanguagesynthesis xilinx_anylanguagebehavioralsimulation} {
  set grp [ipx::get_file_groups $gname -of_objects $core]
  if {$grp eq ""} { continue }
  foreach f [ipx::get_files -of_objects $grp] {
    set n [get_property name $f]
    if {[string match "*../../*" $n]} {
      puts "  removing out-of-tree file: $n"
      ipx::remove_file $n $grp
    }
  }
}
ipx::create_xgui_files $core
ipx::update_checksums $core
ipx::save_core $core
ipx::unload_core $core

puts "===== Opening project ====="
open_project $xpr
set_property part xc7z020clg400-1 [current_project]

puts "Available PYNQ board parts:"
foreach bp [get_board_parts *pynq*] {
  puts "  $bp"
}
if {[llength [get_board_parts tul.com.tw:pynq-z2:part0:1.0]]} {
  set_property board_part tul.com.tw:pynq-z2:part0:1.0 [current_project]
} elseif {[llength [get_board_parts *pynq-z2*]]} {
  set_property board_part [lindex [get_board_parts *pynq-z2*] 0] [current_project]
} else {
  puts "WARNING: PYNQ-Z2 board part not in catalog; using FPGA part only"
}

# Clear ALL stale ip_repo_paths first (prior sessions saved broken split paths),
# then set the correct one using [list] to prevent Tcl word-splitting.
set_property ip_repo_paths {} [current_project]
set_property ip_repo_paths [list $ip_repo] [current_project]
update_ip_catalog -rebuild

puts "User IP catalog:"
foreach d [get_ipdefs -filter {VENDOR == user.org}] {
  puts "  $d"
}
require [get_ipdefs user.org:user:sigmoid_pwl_axi:1.0] "sigmoid_pwl_axi:1.0 not in IP catalog"

# RTL lives inside the packaged IP. Keep project sources from duplicating the top.
foreach f [get_files -quiet {*sigmoid_pwl.v *axi_lite_wrapper.v}] {
  if {[string match "*ip_repo*" [file normalize $f]]} { continue }
  puts "  removing project RTL (packaged IP owns it): $f"
  catch {remove_files $f}
}

puts "===== Block design (fresh rebuild) ====="
# Completely remove old BD from project and disk to avoid dangling interface ports.
set bd_file [get_files -quiet design_1.bd]
if {$bd_file ne ""} {
  puts "  removing old BD from project"
  catch {remove_files -quiet $bd_file}
}
# Delete generated/source BD directories on disk
set bd_srcs_dir [file join $proj_dir sigmoid_accel.srcs sources_1 bd design_1]
set bd_gen_dir  [file join $proj_dir sigmoid_accel.gen  sources_1 bd design_1]
if {[file exists $bd_srcs_dir]} {
  puts "  deleting $bd_srcs_dir"
  file delete -force $bd_srcs_dir
}
if {[file exists $bd_gen_dir]} {
  puts "  deleting $bd_gen_dir"
  file delete -force $bd_gen_dir
}

create_bd_design design_1
current_bd_design [get_bd_designs design_1]

create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 processing_system7_0
apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 \
  -config {make_external "FIXED_IO, DDR" apply_board_preset "1" Master "Disable" Slave "Disable"} \
  [get_bd_cells processing_system7_0]

set_property -dict [list \
  CONFIG.PCW_USE_M_AXI_GP0 {1} \
  CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ {100} \
] [get_bd_cells processing_system7_0]

# Instance name matches software/driver/accel_driver.py default
create_bd_cell -type ip -vlnv user.org:user:sigmoid_pwl_axi:1.0 axi_lite_wrapper_0

apply_bd_automation -rule xilinx.com:bd_rule:axi4 \
  -config {Clk_master {Auto} Clk_slave {Auto} Clk_xbar {Auto} Master {/processing_system7_0/M_AXI_GP0} Slave {/axi_lite_wrapper_0/s_axi} ddr_seg {Auto} intc_ip {New AXI Interconnect} master_apm {0}} \
  [get_bd_intf_pins axi_lite_wrapper_0/s_axi]

assign_bd_address
set addr_seg [get_bd_addr_segs -quiet *axi_lite_wrapper_0*]
require $addr_seg "No address segment created for axi_lite_wrapper_0"
foreach s $addr_seg {
  if {[get_property OFFSET $s] ne ""} {
    set_property offset 0x43C00000 $s
    set_property range 64K $s
    puts "  mapped $s -> 0x43C00000 / 64K"
  }
}

set vstat [validate_bd_design]
puts "===== validate_bd_design: $vstat ====="
save_bd_design
puts "Block design validated and saved"

puts "===== HDL wrapper as top ====="
make_wrapper -files [get_files design_1.bd] -top

# make_wrapper writes the file to disk but does NOT add it to the project.
# Use glob to find it on disk, then add it explicitly.
set gen_dir [file join $proj_dir sigmoid_accel.gen sources_1 bd design_1 hdl]
set wrapper_path [glob -nocomplain [file join $gen_dir design_1_wrapper.v]]
if {[llength $wrapper_path] == 0} {
  set wrapper_path [glob -nocomplain [file join $gen_dir design_1_wrapper.sv]]
}
# Fallback: check srcs dir
if {[llength $wrapper_path] == 0} {
  set wrapper_path [glob -nocomplain [file join $proj_dir sigmoid_accel.srcs sources_1 bd design_1 hdl design_1_wrapper.v]]
}
# Fallback: check if already in project
if {[llength $wrapper_path] == 0} {
  set wrapper_path [get_files -quiet *design_1_wrapper.v]
  if {$wrapper_path eq ""} {
    set wrapper_path [get_files -quiet *design_1_wrapper.sv]
  }
}
require $wrapper_path "design_1_wrapper was not generated"
set wrapper_file [lindex $wrapper_path 0]
puts "  wrapper found: $wrapper_file"
# Use {braces} to prevent Vivado from splitting paths containing spaces
add_files -norecurse [list $wrapper_file]
set_property top design_1_wrapper [current_fileset]
update_compile_order -fileset sources_1
puts "  top = [get_property top [current_fileset]]"

puts "===== Synthesis + implementation + bitstream ====="
if {[llength [get_runs -quiet synth_1]]} { reset_run synth_1 }
if {[llength [get_runs -quiet impl_1]]} { reset_run impl_1 }
launch_runs impl_1 -to_step write_bitstream -jobs 8
wait_on_run impl_1

set impl_status [get_property STATUS [get_runs impl_1]]
set impl_prog   [get_property PROGRESS [get_runs impl_1]]
puts "impl_1 STATUS=$impl_status PROGRESS=$impl_prog"
if {![string match -nocase "*Complete*" $impl_status]} {
  error "Implementation/bitstream failed: $impl_status"
}

puts "===== Export overlay ====="
file mkdir $overlay
set impl_dir [get_property DIRECTORY [get_runs impl_1]]
set bits [glob -nocomplain [file join $impl_dir *.bit]]
require $bits "No .bit in $impl_dir"
file copy -force [lindex $bits 0] [file join $overlay design.bit]
puts "  wrote [file join $overlay design.bit]"

set hwhs [concat \
  [glob -nocomplain [file join $proj_dir sigmoid_accel.gen sources_1 bd design_1 hw_handoff *.hwh]] \
  [glob -nocomplain [file join $proj_dir sigmoid_accel.srcs sources_1 bd design_1 hw_handoff *.hwh]] \
  [glob -nocomplain [file join $proj_dir ** *.hwh]] \
]
require $hwhs "No .hwh generated"
file copy -force [lindex $hwhs 0] [file join $overlay design.hwh]
puts "  wrote [file join $overlay design.hwh] from [lindex $hwhs 0]"

puts "===== DONE ====="
exit
