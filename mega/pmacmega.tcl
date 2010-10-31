#!/bin/env tclkit8.6
#
set top /home/john/mmti/pmac

source $top/serv/server.tcl
source $top/mega/mega.conf
source $top/mega/mega-sim.tcl
source $top/mega/mega-sources.tcl

source $top/mmirs/wheelpair.tcl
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

  wheelpair mega PMACMEGA filter { top bot }


#wheelpair command

  pmac::start   [lindex $argv 0] mega PMACMEGA $pmac
  msg_allow  PMACMEGA *
  msg_up     PMACMEGA

  vwait forever
