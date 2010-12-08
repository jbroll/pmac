#!/bin/env tclkit8.6
#
set top ..

source $top/serv/server.tcl
source $top/nirmos/nirmos.conf
source $top/nirmos/nirmos-sim.tcl
source $top/nirmos/nirmos-sources.tcl

source $top/bino/changer.tcl

source $top/mmirs/shim.tcl
source $top/mmirs/wheelpair.tcl

#
# Environment
#
if { $::env(HOST) eq "chomp" } {
    set pmac pmacbino
} else {
    set pmac pmacmmirs
}

    msg_server PMACNIRMOS
    pmac::server  [lindex $argv 0] nirmos PMACNIRMOS $pmac

    wheelpair nirmos PMACNIRMOS filter { top bot }

    changer create ::nirmos::mask-changer	nirmos mask /data/mmti/etc/nirmos/mask.state	\
	    -axes    { maskArmAxis maskElevAxis }						\
	    -subpins { null { {} 3 } }


msg_allow  PMACNIRMOS *
msg_up     PMACNIRMOS

vwait forever

