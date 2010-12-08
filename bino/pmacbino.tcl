#!/bin/env tclkit8.6
#
set top ..

package require TclOO


source $top/serv/server.tcl
source $top/bino/bino.conf
source $top/bino/bino-sim.tcl
source $top/bino/changer.tcl
source $top/bino/bino-sources.tcl

source $top/mmirs/shim.tcl

#
# Environment
#
if { $::env(HOST) eq "chomp" } {
    set pmac pmacbino
} else {
    set pmac pmacmmirs
}

  msg_server PMACBINO
  pmac::server  [lindex $argv 0] bino PMACBINO $pmac


	lappend ::auto_path /data/mmti/src/pmac/bino

	# Mask changer assembly
	#
	changer create ::bino::mask-changer	bino mask /data/mmti/etc/bino/mask.state		\
		-axes 	 { maskArmAxis maskElevAxis }						\
		-subpins   { null { {} 3 } }


	# Filter changer assembly
	#
	changer create ::bino::filter-changer	bino filter /data/mmti/etc/bino/filter.state	\
		-axes 	 { filterArmAxis filterElevAxis }


	# Grating changer assembly
	#
	changer create ::bino::grating1-changer bino grating1 /data/mmti/etc/bino/grating1.state	\
		-axes 	 { grating1ArmAxis grating1TiltAxis }					\
		-subpins { current { slot1 3 slot2 3 slot3 3 slot4 3 } }			\
		-hold 1

	changer create ::bino::grating2-changer bino grating2 /data/mmti/etc/bino/grating2.state	\
		-axes 	 { grating2ArmAxis grating2TiltAxis }					\
		-subpins { current { slot1 3 slot2 3 slot3 3 slot4 3 } }			\
		-hold 1


	msg_srvcoro PMACBINO mask-changer     { args } { ::bino::mask-changer	  {*}$args }
	msg_srvcoro PMACBINO filter-changer   { args } { ::bino::filter-changer	  {*}$args }
	msg_srvcoro PMACBINO grating1-changer { args } { ::bino::grating1-changer {*}$args }
	msg_srvcoro PMACBINO grating2-changer { args } { ::bino::grating2-changer {*}$args }

	msg_publish PMACBINO  grating1	::bino::grating1
	msg_publish PMACBINO  grating2	::bino::grating2
	msg_publish PMACBINO  mask	::bino::mask

 	pmac:command $::PMAC "i7210=7"
 	pmac:command $::PMAC "i7216=3"
 	pmac:command $::PMAC "i7220=0"

 	pmac:command $::PMAC "i7310=7"
 	pmac:command $::PMAC "i7320=3"
	
	pmac:command $::PMAC "enable plc [::preprocess::BinoInit]"

	set ::bino::maskArmBrakeTimeout		30
	set ::bino::maskElevBrakeTimeout	30
	set ::bino::grating1ArmBrakeTimeout	30
	set ::bino::grating1TiltBrakeTimeout	30
	set ::bino::grating2ArmBrakeTimeout	30
	set ::bino::grating2TiltBrakeTimeout	30

	rename grating1ArmAxis  	     _grating1ArmAxis
	rename grating1TiltAxis 	     _grating1TiltAxis

	proc grating1ArmAxis-check { where args } {
	    set enga $::bino::grating1ArmAxisEngage
	    set tilt $::bino::grating1TiltAxisHomed

	    switch { $where } {
		home {
		    if { $enga } {
			if { !$tilt } {
			    error "Engaged flag is set cannot home arm"
			} else {
			    grating1Tilt empty
			}
		    }
		}
		default {
		    set slot [::bino::grating1-changer current]
		    switch $slot {
			empty   {
			    set pins 0
			    set frame $::bino::grating1FramePresent]
			    if { $frame } {
				error "Cannot move arm to empty with frame on turntable"
			    }
			}
			default {
			    if { $::bino::grating1ArmAxisEngage] 		\
			     && ( $args eq "hold" || $args eq "select" ) } {
				set pins 0
			    } else {
				if { [catch { set pins [set ::bino::grating1${slot}PinsAreLocked] }] } {
				    error "Cannot move arm when not at a slot"
				}
			    }
			    set frame [getVar grating1FramePresent]
			    set slotx [getVar grating1${slot}Frame]

			    if { $frame && $slotx } {
				error "Cannot move arm if frame on turntable and frame in current slot"
			    }
			}
		    }
		    if { $pins } {
			error "Cannot move arm if pins for [grating-changer current] are not out"
		    }
		}
	    }
	    _grating1ArmAxis-check  $where {*}$args
	}

	proc grating1TiltAxis-check { where args } {
	    set actual $::bino::grating1ArmAxisActual
	    set status $::bino::grating1ArmAxisName]

	    switch { $status } {
		operate -
		select  {
		}
		default {
		    error "grating1 Arm not in the operate or select position"
		}
	    }

	    set arm  $::bino::grating1ArmAxisHomed
	    if { !$enga && !$arm } {
		error "grating1Arm not homed?"
	    }

	    set enga $::bino::grating1ArmAxisEngage
	    set load $::bino::grating1ArmAxisLoad

	    if { !$load && ! $enga } {
		error "grating arm load or engage fiducial must be set"
	    }

	    
	    if { $::bino::grating1AllPinsAreLocked } {
		error "all grating 1 pins must in inserted to move tilt : $::bino::grating1AllPinsAreLocked"
	    }

	    _grating1TiltAxis-check  $where {*}$args
	}

	proc grating1ArmAxis  { where } { _grating1ArmAxis $where }
	proc grating1TiltAxis { where } {
	    _grating1TiltAxis $where

	    switch $where {
		home {
		    set frame $::bino::grating1FramePresent

		    if { !$frame } { 
		        ::bino::grating-changer current empty
		    }
		}
	    }
	}

	rename mask         	     {}
	rename maskArmAxis  	     _maskArmAxis
	rename maskElevAxis 	     _maskElevAxis

	rename mask-check            {}
	rename maskArmAxis-check     _maskArmAxis-check
	rename maskElevAxis-check    _maskElevAxis-check

	proc ::mask          { args  } { error "cannot move mask axes together" }
	proc ::mask-check    { args  } { error "cannot move mask axes together" }


	proc maskArmAxis-check { where args } {
	    if { $::bino::maskPinsAreLocked || !$::bino::maskPinsAreUnLocked } {
		error "cannot move mask arm when pins are locked"
	    }

	    _maskArmAxis-check  $where {*}$args
	}

	proc maskArmAxis { where args } {
	    _maskArmAxis	$where {*}$args

	    switch $where {
		home {
		    set ::bino::maskArmAxisPLimPos 427
		}
	    }
	}

	proc maskElevAxis-check { where args } {
	    if { !$::bino::maskPinsAreLocked || $::bino::maskPinsAreUnLocked } {
		error "cannot move mask elevator when pins are unlocked"
	    }

	    _maskElevAxis-check  $where {*}$args
	}

	proc maskElevAxis { where args } {
	    _maskElevAxis  $where {*}$args
	}
	
pmac::start  [lindex $argv 0] bino PMACBINO $pmac
msg_allow  PMACBINO *
msg_up     PMACBINO

vwait forever

