#!/bin/env tclkit8.6
#
set top /home/john/mmti/pmac

source $top/serv/server.tcl
source $top/mega/mega.conf
source $top/mega/mega-sim.tcl
source $top/mega/mega-sources.tcl

source $top/mmirs/shim.tcl

#
# Environment
#
if { $::env(HOST) eq "chomp" } {
    set pmac pmacbino
} else {
    set pmac pmacmega
}

  msg_server PMACMEGA
  pmac::server  [lindex $argv 0] mega PMACMEGA $pmac


  pmac::start  [lindex $argv 0] bino PMACBINO $pmac
  msg_allow  PMACBINO *
  msg_up     PMACBINO

  vwait forever
