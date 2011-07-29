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


	lappend ::auto_path /data/mmti/src/pmac/bino

	# Mask changer assembly
	#
	changer create ::bino::mask-changer	bino mask /data/mmti/etc/bino/mask.state	\
		-axes 	 { maskArmAxis maskElevAxis }						\
		-subpins   { null { {} 3 } }


	# Filter changer assembly
	#
	changer create ::bino::filter-changer	bino filter /data/mmti/etc/bino/filter.state	\
		-axes 	 { filterArmAxis filterElevAxis }


	# Grating changer assembly
	#
	changer create ::bino::grating1-changer bino grating1 /data/mmti/etc/bino/grating1.state\
		-axes 	 { grating1ArmAxis grating1TiltAxis }					\
		-subpins { current { slot1 3 slot2 3 slot3 3 slot4 3 } }			\
		-hold 1

	changer create ::bino::grating2-changer bino grating2 /data/mmti/etc/bino/grating2.state\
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

	pmac:command $::PMAC "enable plc [::preprocess::BinoInit]"

	set ::bino::maskArmBrakeTimeout		30
	set ::bino::maskElevBrakeTimeout	30
	set ::bino::grating1ArmBrakeTimeout	30
	set ::bino::grating1TiltBrakeTimeout	30
	set ::bino::grating2ArmBrakeTimeout	30
	set ::bino::grating2TiltBrakeTimeout	30

	rename grating1ArmAxis  	     _grating1ArmAxis
	rename grating2ArmAxis  	     _grating2ArmAxis
	rename grating1ArmAxis-check  	     _grating1ArmAxis-check
	rename grating2ArmAxis-check  	     _grating2ArmAxis-check

	proc   grating1ArmAxis        { args } { gratingArmAxis        1 {*}$args }
	proc   grating2ArmAxis        { args } { gratingArmAxis        2 {*}$args }
	proc   grating1ArmAxis-check  { args } { gratingArmAxis-check  1 {*}$args }
	proc   grating2ArmAxis-check  { args } { gratingArmAxis-check  2 {*}$args }

	rename grating1TiltAxis 	     _grating1TiltAxis
	rename grating2TiltAxis 	     _grating2TiltAxis
	rename grating1TiltAxis-check 	     _grating1TiltAxis-check
	rename grating2TiltAxis-check 	     _grating2TiltAxis-check

	proc   grating1TiltAxis       { args } { gratingTiltAxis       1 {*}$args }
	proc   grating2TiltAxis       { args } { gratingTiltAxis       2 {*}$args }
	proc   grating1TiltAxis-check { args } { gratingTiltAxis-check 1 {*}$args }
	proc   grating2TiltAxis-check { args } { gratingTiltAxis-check 2 {*}$args }

	proc gratingArmAxis-check { which where args } {
	    set enga [set ::bino::grating${which}ArmAxisEngage]
	    set tilt [set ::bino::grating${which}TiltAxisHomed]

	    switch { $where } {
		home {
		    if { $enga } {
			if { !$tilt } {
			    error "grating$which: Engaged flag is set cannot home arm"
			} else {
			    grating${which}Tilt empty
			}
		    }
		}
		default {
		    set slot [::bino::grating${which}-changer current]
		    switch $slot {
			empty   {
			    set pins 0
			    set frame [set ::bino::grating${which}FramePresent]
			    if { $frame } {
				error "Cannot move arm to empty with frame on turntable"
			    }
			}
			default {
			    if { [set ::bino::grating${which}ArmAxisEngage] 		\
			     && ( $args eq "hold" || $args eq "select" ) } {
				set pins 0
			    } else {
				if { [catch { set pins [set ::bino::grating${which}${slot}PinsAreLocked] }] } {
				    error "grating$which: Cannot move arm when not at a slot"
				}
			    }
			    set frame [set ::bino::grating${which}FramePresent]
			    set slotx [set ::bino::grating${which}${slot}Frame]

			    if { $frame && $slotx } {
				error "grating$which: Cannot move arm if frame on turntable and frame in current slot"
			    }
			}
		    }
		    if { $pins } {
			error "grating$which: Cannot move arm if pins for [grating${which}-changer current] are not out"
		    }
		}
	    }
	    _grating${which}ArmAxis-check $where {*}$args
	}

	proc gratingTiltAxis-check { which where args } {
	    set actual [set ::bino::grating${which}ArmAxisActual]
	    set status [set ::bino::grating${which}ArmAxisName]

	    switch $status {
		operate - select  { }
		default {
		    error "grating${which} Arm not in the operate or select position"
		}
	    }

	    set arm  [set ::bino::grating${which}ArmAxisHomed]

	    if { !$arm } {
		error "grating${which}Arm not homed?"
	    }

	    set enga [set ::bino::grating${which}ArmAxisEngage]
	    set load [set ::bino::grating${which}ArmAxisLoad]

	    if { !$load && ! $enga } {
		error "grating arm load or engage fiducial must be set"
	    }

	    
	    if { [set ::bino::grating${which}AllPinsAreLocked] } {
		error "all grating ${which} pins must in inserted to move tilt : [set ::bino::grating${which}1AllPinsAreLocked]"
	    }

	    _grating${which}TiltAxis-check  $where {*}$args
	}

	proc gratingArmAxis   { which where args } { _grating${which}ArmAxis $where {*}$args }
	proc gratingTiltAxis { which where args } {
	    _grating${which}TiltAxis $where {*}$args

	    switch $where {
		home {
		    set frame [set ::bino::grating${which}FramePresent]

		    if { !$frame } { 
		        ::bino::grating${which}-changer current empty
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
	
set ::PMAC_DEBUG 1

pmac::start  [lindex $argv 0] bino PMACBINO $pmac
msg_allow  PMACBINO *
msg_up     PMACBINO

vwait forever

