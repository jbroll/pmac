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
source $top/bino/bino-sources.tcl

source $top/bino/changer.tcl

source $top/mmirs/shim.tcl


proc // { args } {}

proc bino-Ok? {} {
    if {  $::bino::EStop == $::bino::EStopErrorState } { error "EStop is pressed" }

    if { !$::Match           } { error "PMAC program does not match" }
    if { !$::bino::Safe2Move } { error "Safe2Move not set?" }
    if { !$::bino::EncoderOK } { error "EncoderOK not set?" }
}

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
  if { [catch { pmac::server  [lindex $argv 0] bino PMACBINO $pmac } reply] } { puts $reply; exit }

    source grating.tcl
    source filter.tcl
    source mask.tcl
    source wfs.tcl

    source clock.tcl
    source shutter.tcl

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

#traceproc + ::pmac::* - ::pmac::cs-handle-done - ::pmac::setvalue - ::pmac::sim-* - ::pmac::update
#traceproc + ::bino::sim-set*

proc printme { name indx op } {
     upvar $name v
     puts "PrintME $name $v $op"
}

vwait forever

