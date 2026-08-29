# Package sigmoid_pwl_axi: AXI4-Lite + 100 MHz clock + ACTIVE_LOW reset.
# Run with Vivado 2025.2:
#   C:\AMDDesignTools\2025.2\Vivado\bin\vivado.bat -mode batch -source this_file.tcl

set ip_dir {C:/Work/Projects/AI Hardware Accelerator Sub-block/hardware/ip_repo/sigmoid_pwl_axi}
set xml    [file join $ip_dir component.xml]

proc ensure_bus_param {busif pname pval} {
  if {[llength [ipx::get_bus_parameters $pname -of_objects $busif]] == 0} {
    ipx::add_bus_parameter $pname $busif
  }
  set_property value $pval [ipx::get_bus_parameters $pname -of_objects $busif]
}

if {![file exists $xml]} {
  error "component.xml not found: $xml"
}

ipx::open_core $xml
set core [ipx::current_core]

set_property vendor user.org $core
set_property library user $core
set_property name sigmoid_pwl_axi $core
set_property version 1.0 $core
set_property display_name {PWL Sigmoid AXI-Lite Accelerator} $core
set_property description {Q4.12 piecewise-linear sigmoid accelerator for PYNQ-Z2} $core

# AXI slave must be aximm, not the GUI display name "AXI4-Lite"
set axi [ipx::get_bus_interfaces s_axi -of_objects $core]
if {$axi eq ""} {
  error "s_axi bus interface is missing"
}
set_property abstraction_type_vlnv xilinx.com:interface:aximm_rtl:1.0 $axi
set_property bus_type_vlnv xilinx.com:interface:aximm:1.0 $axi
set_property interface_mode slave $axi
ensure_bus_param $axi PROTOCOL AXI4LITE

# Clock: 100 MHz, tied to s_axi and s_axi_aresetn
set clk [ipx::get_bus_interfaces s_axi_aclk -of_objects $core]
if {$clk eq ""} {
  ipx::add_bus_interface s_axi_aclk $core
  set clk [ipx::get_bus_interfaces s_axi_aclk -of_objects $core]
  set_property abstraction_type_vlnv xilinx.com:signal:clock_rtl:1.0 $clk
  set_property bus_type_vlnv xilinx.com:signal:clock:1.0 $clk
  set_property interface_mode slave $clk
  ipx::add_port_map CLK $clk
  set_property physical_name s_axi_aclk [ipx::get_port_maps CLK -of_objects $clk]
}
ensure_bus_param $clk FREQ_HZ 100000000
ensure_bus_param $clk ASSOCIATED_BUSIF s_axi
ensure_bus_param $clk ASSOCIATED_RESET s_axi_aresetn

# Reset polarity
set rst [ipx::get_bus_interfaces s_axi_aresetn -of_objects $core]
if {$rst eq ""} {
  ipx::add_bus_interface s_axi_aresetn $core
  set rst [ipx::get_bus_interfaces s_axi_aresetn -of_objects $core]
  set_property abstraction_type_vlnv xilinx.com:signal:reset_rtl:1.0 $rst
  set_property bus_type_vlnv xilinx.com:signal:reset:1.0 $rst
  set_property interface_mode slave $rst
  ipx::add_port_map RST $rst
  set_property physical_name s_axi_aresetn [ipx::get_port_maps RST -of_objects $rst]
}
ensure_bus_param $rst POLARITY ACTIVE_LOW

ipx::create_xgui_files $core
ipx::update_checksums $core
set integrity [ipx::check_integrity $core]
ipx::save_core $core

puts "===== CLOCK PARAMETERS ====="
foreach p [ipx::get_bus_parameters -of_objects $clk] {
  puts "  [get_property name $p] = [get_property value $p]"
}
puts "===== RESET PARAMETERS ====="
foreach p [ipx::get_bus_parameters -of_objects $rst] {
  puts "  [get_property name $p] = [get_property value $p]"
}
puts "===== AXI INTERFACE ====="
puts "  bus_type_vlnv = [get_property bus_type_vlnv $axi]"
puts "  abstraction  = [get_property abstraction_type_vlnv $axi]"
puts "  mode         = [get_property interface_mode $axi]"
foreach p [ipx::get_bus_parameters -of_objects $axi] {
  puts "  [get_property name $p] = [get_property value $p]"
}
puts "===== INTEGRITY ====="
puts $integrity

ipx::unload_core $core
puts "IP packaging complete: frequency 100000000, polarity ACTIVE_LOW"
exit
