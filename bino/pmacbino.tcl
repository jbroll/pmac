#!/bin/env tclkit8.6
#
set top ..

package require TclOO

source $top/serv/server.tcl
source $top/bino/bino.conf
source $top/bino/bino-sim.tcl
source $top/bino/bino-sources.tcl

source $top/bino/changer.tcl

source $top/mmirs/shim.tcl


proc // { args } {}

#
# Environment
#
if { $::env(HOST) eq "chomp" } {
    set pmac pmacbinoA
} else {
    set pmac pmacmmirs
}

  if { [lindex $argv 0] eq "-pmac" } {
	set pmac [lindex $argv 1]
	set argv [lrange $argv 2 end]
  }

  msg_server PMACBINO
  pmac::server  [lindex $argv 0] bino PMACBINO $pmac

    source grating.tcl
    source filter.tcl
    source mask.tcl
    source wfs.tcl

	pmac:command $::PMAC "enable plc [::preprocess::BinoInit]"


set ::PMAC_DEBUG 1

pmac::start  [lindex $argv 0] bino PMACBINO $pmac

puts HERE
set ::bino::wfsXAmpEnbl 0
set ::bino::wfsXAmpEnbl 1
pmac:command $::PMAC "&[preprocess::wfsXCNumber]#[preprocess::wfsXMotor]o0"

exit


msg_allow  PMACBINO *
msg_up     PMACBINO

vwait forever

