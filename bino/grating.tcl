    # Grating changer assembly
    #
    changer create ::bino::grating1-changer bino grating1 /data/mmti/etc/bino/grating1.current\
	    -axes 	 { grating1Arm grating1Tilt }					\
	    -subpins { current { slot1 3 slot2 3 slot3 3 slot4 3 } }			\
	    -hold 1

    changer create ::bino::grating2-changer bino grating2 /data/mmti/etc/bino/grating2.current\
	    -axes 	 { grating2Arm grating2Tilt }					\
	    -subpins { current { slot1 3 slot2 3 slot3 3 slot4 3 } }			\
	    -hold 1

    msg_srvcoro PMACBINO grating1-changer { args } { ::bino::grating1-changer {*}$args }
    msg_srvcoro PMACBINO grating2-changer { args } { ::bino::grating2-changer {*}$args }

    msg_publish PMACBINO  grating1	::bino::grating1
    msg_publish PMACBINO  grating2	::bino::grating2

    msg_publish PMACBINO grating1Selected ::bino::grating1Selected
    msg_publish PMACBINO grating2Selected ::bino::grating2Selected

    shim   grating1Arm        { args } { gratingArm        1 {*}$args }
    shim   grating2Arm        { args } { gratingArm        2 {*}$args }
    shim   grating1Arm-check  { args } { gratingArm-check  1 {*}$args }
    shim   grating2Arm-check  { args } { gratingArm-check  2 {*}$args }

    shim   grating1Tilt       { args } { gratingTilt       1 {*}$args }
    shim   grating2Tilt       { args } { gratingTilt       2 {*}$args }
    shim   grating1Tilt-check { args } { gratingTilt-check 1 {*}$args }
    shim   grating2Tilt-check { args } { gratingTilt-check 2 {*}$args }

    # Create FrameSense variables for empty position; set to 0 to mean nothing in the sensor (FB 998)

    set ::bino::grating1emptyFrameSense 0
    set ::bino::grating2emptyFrameSense 0

    proc gratingArm-check { which where args } {

	puts "in proc gratingArm-check $which $where $args"

	set enga [set ::bino::grating${which}ArmClear]

	switch { $where } {
	    home {
		if { $enga } {
		    if { ![set ::bino::grating${which}TiltHomed] } {
			error "grating$which: Clear flag is set cannot home arm"
		    } else {
			grating${which}Tilt empty
		    }
		}
	    }
	    default {
		if { ![set ::bino::grating${which}TiltHomed] } {
		    error "grating$which: Cannot move arm if tilt not homed"
		} 

		set slot [::bino::grating${which}-changer current]

		switch $slot {
		    {} { 	error "grating$which: Cannot move arm when not at a slot" }

		    empty   {
			set pins 0

			if { [set ::bino::grating${which}FrameDeployed] } {
			    error "grating$which: Cannot move arm when at empty with frame on turntable"
			}
		    }
		    default {
			if { $enga && ( $where eq "hold" || $where eq "select" ) } {
			    set pins 0
			} else {
			    set pins [set ::bino::grating${which}${slot}PinsAreUnLocked]
			}

			if { [set ::bino::grating${which}FrameDeployed] && [set ::bino::grating${which}${slot}FrameSense] } {
			    error "grating$which: Cannot move arm if frame on turntable and frame in current slot"
			}
		    }
		}
		if { $pins } {
		    error "grating$which: Cannot move arm if pins for [grating${which}-changer current] are not unlocked : $pins"
		}
	    }
	}

	shim:next grating${which}Arm-check $where {*}$args
    }

    proc gratingTilt-check { which where args } {
	set enga [set ::bino::grating${which}ArmClear]
	set load [set ::bino::grating${which}ArmLoad]

	if { !$enga && !$load } {
	    error "grating$which: arm load or Clear fiducial must be set"
	}

	switch [set ::bino::grating${which}ArmName] {
	    load - select  { }
	    default {
		error "grating${which} Arm not in the load or select position"
	    }
	}
	
	if { [set ::bino::grating${which}AllPinsAreLocked] != 0xFF } {
	    error "grating$which: all pins must be locked to move tilt : [set ::bino::grating${which}AllPinsAreLocked]"
	}

	shim:next grating${which}Tilt-check  $where {*}$args
    }

    proc gratingArm { which where args } {

	puts "in proc gratingArm: $which $where $args"

        # 16 Jan 2014: AHM Added this check to match shim maskArm code in mask.tcl; otherwise 
        # get "grating${which}Arm has no position named home" when try to home grating 1 or 2 Arm
	#
        if { $where == "home" } {
            shim:next grating${which}Arm $where {*}$args
            return
        }

	set start [set ::bino::grating${which}ArmActual]	; # This logic tracks when gratings move into the beam
	set target [::lookup bino grating${which}Arm $where]
	set slot [::bino::grating${which}-changer current]

	upvar ::bino::grating${which}${slot}FrameSense	FrameSense		;# FB 998
	upvar ::bino::grating${which}ArmClear		ArmClear
	upvar ::bino::grating${which}ArmActual		ArmActual
	upvar ::bino::grating${which}Selected		Selected
	
        if { $target > $ArmActual && [set ::bino::grating${which}FrameDeployed] && [set ::bino::grating${which}TiltName] eq "empty" } {
            # Moving towards changer with a grating, when changer is in empty position: FAIL     FB 1011
            #
            error "Cannot move arm with item towards grating${which} changer when not at a real slot"
        }

	# Allow tracking of possibly moving grating from 1 slot to another.
	# TiltName may be "slotN" or the name of the grating.  BOZO: move this out of here and 
	# mask and filter to changer.tcl when fix FB 950?
	#
	if { $FrameSense && $ArmClear && $target < $ArmActual } {
	    set ::bino::grating${which}Selected [set ::bino::grating${which}TiltName]
	}

    	shim:next grating${which}Arm $where {*}$args

	if { $ArmClear && $target > $start } {
	    if { $Selected ne {} } {
		if { $Selected ne [set ::bino::grating${which}TiltName] } {
		    ::lookupRemap bino grating${which}Tilt [set ::bino::grating${which}Selected] [set ::bino::grating${which}TiltSlot]
		    ::bino::grating${which}-changer write-tags 
		}

		set ::bino::grating${which}Selected {}
	    }
	}

	switch $where {
	    home {
		set ::bino::grating${which}ArmPLimPos 501.25
	    }
	}
    }
    proc gratingTilt { which where args } {
	shim:next grating${which}Tilt $where {*}$args

	switch $where {
	    home {
		set frame [set ::bino::grating${which}FrameDeployed]

		if { !$frame } { 
		    ::bino::grating${which}-changer current empty
		}
	    }
	}
    }
