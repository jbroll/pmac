#!/usr/bin/env tclkit8.6
#
set top ..

lappend auto_path /Users/john/lib/tcllib-1.15/modules

source $top/serv/server.tcl
source $top/nirmos/nirmos.conf
source $top/nirmos/nirmos-sim.tcl
source $top/nirmos/nirmos-sources.tcl

source $top/bino/changer.tcl

source $top/mmirs/shim.tcl
source $top/mmirs/wheelpair.tcl

set pmac pmacnirmos

    msg_server PMACNIRMOS
    msg_allow  PMACNIRMOS localhost
    pmac::server  [lindex $argv 0] nirmos PMACNIRMOS $pmac

    wheelpair nirmos PMACNIRMOS filter { top bot }

    changer create ::nirmos::mask-changer	nirmos mask /data/mmti/etc/nirmos/mask.state	\
	    -axes    { maskArm maskElev maskPins }

    oo::objdefine ::nirmos::mask-changer {
	variable dash setup     cslist    prefix	  	\
		 current   changer   command   stateFile 	\
		 hold	  null 					\
		 state axes pins subpins 

	method pins { where } {
	    my move [lindex $axes 2] $where
	}
    }

    msg_srvcoro PMACNIRMOS mask-changer     { args } { ::nirmos::mask-changer         {*}$args }
    msg_publish PMACNIRMOS mask         ::nirmos::mask
    msg_publish PMACNIRMOS maskSelected ::nirmos::maskSelected


    shim maskArm-check { where args } {
	if { [set ::nirmos::fiberArmActual] < [preprocess::fiberArmRetracted] } {
	    error "Cannot move maskArm without fiberArm retracted"
	}
	if { [set ::nirmos::maskGateActual] < [preprocess::maskGateUp] } {
	    error "Cannot move maskArm without maskGate Up"
	}
	if { [set ::nirmos::maskShieldActual] > [preprocess::maskShieldUp] } {
	    error "Cannot move maskArm without maskShield Up"
	}
	if { $::nirmos::maskPinsAreLocked || !$::nirmos::maskPinsAreUnLocked } {
	    error "cannot move mask arm when pins are locked"
	}

	set where [::lookup nirmos maskArm $where]

	if { $where > $::nirmos::maskArmActual && $::nirmos::maskFrameSense }  {
	    error "cannot move mask arm towards elevator with FrameSense"
	}

	shim:next maskArm-check $where {*}$args
    }
    shim maskArm { where args } {
	set start $::nirmos::maskArmActual
	set target [::lookup nirmos maskArm $where]

	if { $::nirmos::maskFrameSense		\
	  && $::nirmos::maskArmEngage		\
	  && $target < $::nirmos::maskArmActual } {
	    set ::nirmos::maskSelected $::nirmos::maskElevName
	}

	shim:next maskArm $where {*}$args

	if {!$::nirmos::maskFrameSense 		\
	  && $::nirmos::maskArmEngage		\
	  && $target > $start } {
	    if { $::nirmos::maskSelected ne {} } {
		if { $::nirmos::maskSelected ne $::nirmos::maskElevName } {
		    ::lookupRemap nirmos maskElev $::nirmos::maskSelected $::nirmos::maskElevSlot
		    ::nirmos::mask-changer write-tags 
		}

		set ::nirmos::maskSelected {}
	    }
	}
    }

    shim maskElev-check { args } {
	if { !$::nirmos::maskPinsAreLocked || $::nirmos::maskPinsAreUnLocked } {
	    error "cannot move mask elevator when pins are unlocked"
	}

	shim:next maskElev-check  {*}$args
    }

    shim fiberArm-check { args } {
	if { [set ::nirmos::maskArmActual] > 0 } {
	    error "Cannot move fiberArm without maskArm retracted"
	}

	shim:next fiberArm-check  {*}$args
    }


    pmac::start  [lindex $argv 0] bino PMACBINO $pmac

    msg_allow  PMACNIRMOS *
    msg_up     PMACNIRMOS

    vwait forever

