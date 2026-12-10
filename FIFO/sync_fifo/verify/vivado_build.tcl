#Arty 100T, which i have and can later test on.
set part xc7a100tcsg324-1
set jobs 4

set root [file normalize [file dirname [info script]]]
set proj_dir [file normalize [file join $root ..]]
set top_module [file tail $proj_dir]
set src [file join $proj_dir src]
set out [file join $root build vivado]


set top_module $top_module
set srcs [lsort [glob -nocomplain -directory $src *.sv]]
if {[llength $srcs] == 0} {
  error "No .sv files found in $src"
}

set params {}

file mkdir $out
set_param general.maxThreads $jobs

foreach arg $argv {
  if {[regexp {^([^=]+)=(.+)$} $arg -> k v]} {
    dict set params $k $v
  }
}

set gen_args {}
foreach {key val} $params {
  lappend gen_args -generic "${key}=${val}"
}

read_verilog -sv $srcs
synth_design -top $top_module -part $part {*}$gen_args -mode out_of_context
opt_design

create_clock -period 10.000 -name sys_clk [get_ports clk]

report_methodology -file $out/methodology.rpt
report_utilization -file $out/utilization_synth.rpt
report_timing_summary -file $out/timing.rpt -max_paths 5