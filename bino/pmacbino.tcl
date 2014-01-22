#!/usr/bin/env tclkit8.6.1
#
lappend auto_path /data/mmti/lib/tcllib1.13/modules
lappend auto_path /Users/john/lib/tcllib-1.15/modules

set top ..

set ::src /data/mmti/src/pmac/bino

package require TclOO
package require math::geometry

source trace.tcl
source yield-while.tcl

source $top/serv/server.tcl
source $top/bino/bino.conf
source $top/bino/bino-sim.tcl
source $top/bino/bino-phase-amps.tcl
source $top/bino/bino-sources.tcl

source $top/bino/changer.tcl

source $top/mmirs/shim.tcl


proc // { args } {}

#
# Environment
#
if { [info exists ::env(HOST)] && $::env(HOST) eq "chomp" } {
    set pmac pmacbinoA
} else {
    set pmac pmacmmirs
}

#####################set pmac pmacbinoB


  if { [lindex $argv 0] eq "-pmac" } {
	set pmac [lindex $argv 1]
	set argv [lrange $argv 2 end]
  }

  msg_server PMACBINO

  msg_srvproc PMACBINO mcu { args } {
	#puts "pmacbino mcu: MCU $::MCU, args $args"
	set sock $::MCU
        switch $args {
            ECY -
            ECN {
                puts  $sock "$args\r"
                flush $sock
                after 100
                fconfigure $sock -blocking 0
		set reply [gets $sock]
                close $sock
                return $reply
            }
            default {
                error "unknown value $args for mcu"
            }
        }
  }
  proc clear-sock { sock } {
	fconfigure $sock -blocking no
	while { [set reply [gets $sock]] != "" } { puts "Clear : $reply" }
	fconfigure $sock -blocking yes
  }





  # loop through axes and generate all the server procs and attach them to PMACBINO
  # NOTE: the msg_server call above could be moved to pmac::server?
  #
  if { [catch { pmac::server  [lindex $argv 0] bino PMACBINO $pmac } reply] } { puts $reply; exit }

    # The files below contain coordinate system- and axis-specific code, including
    # shims for the generic procs created by pmac::server.
    #
    source grating.tcl
    source filter.tcl
    source mask.tcl
    source wfs.tcl

    source clock.tcl
    source shutter.tcl

    # shims for coordinate systems that don't otherwise need any specific code
    #
    source shims.tcl

    # proc ::mcu in bino-sim.tcl will run if we are in simulation, so don't need to
    # set MCU for simulation

    if { ![pmac::simulator bino] } {
	set MCU [socket 192.168.1.87 4003]
	clear-sock $::MCU
    }

    pmac:command $::PMAC "enable plc [::preprocess::BinoInit]"

    pmac::start  [lindex $argv 0] bino PMACBINO $pmac


set ::PMAC_DEBUG 0
    pmac:command $::PMAC {i124=$100001}

puts "FIXME : i124=[pmac:command $::PMAC i124]"


#set ::bino::wfsXAmpEnbl 0
#set ::bino::wfsXAmpEnbl 1
#pmac:command $::PMAC "&[preprocess::wfsXCNumber]#[preprocess::wfsXMotor]o0"

msg_allow  PMACBINO *
msg_up     PMACBINO

traceproc + ::pmac::* - ::pmac::cs-handle-done - ::pmac::setvalue - ::pmac::sim-* - ::pmac::update
#traceproc + ::bino::sim-set*

proc printme { name indx op } {
     upvar $name v
     puts "PrintME $name $v $op"
}

vwait forever

