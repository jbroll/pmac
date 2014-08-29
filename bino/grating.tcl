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

    shim   grating1Arm        { args } { gratingArm        1 {*}$args }
    shim   grating2Arm        { args } { gratingArm        2 {*}$args }
    shim   grating1Arm-check  { args } { gratingArm-check  1 {*}$args }
    shim   grating2Arm-check  { args } { gratingArm-check  2 {*}$args }

    shim   grating1Tilt       { args } { gratingTilt       1 {*}$args }
    shim   grating2Tilt       { args } { gratingTilt       2 {*}$args }
    shim   grating1Tilt-check { args } { gratingTilt-check 1 {*}$args }
    shim   grating2Tilt-check { args } { gratingTilt-check 2 {*}$args }

    # Create FrameSense variables for open position; set to 0 to mean nothing in the sensor (FB 998)

    set ::bino::grating1openFrameSense 0
    set ::bino::grating2openFrameSense 0

    proc gratingArm-check { which where args } {

	puts "in proc gratingArm-check $which $where $args"

	# These fiducial switch values are independent of whether the arm is homed or not

	set armClear [set ::bino::grating${which}ArmClear]
	set armLoad [set ::bino::grating${which}ArmLoad ]
	set armName [set ::bino::grating${which}ArmName ]
	set armActual [set ::bino::grating${which}ArmActual ]

	switch $where {
	    home {

                # The arm may only be homed from the Load position.
                # If arm is in Load position (fiducial switch set), it is safely out 
                # of the way of the Tilt and can be homed, even if it is holding an item.
                # Unlocking pins is not required to move the arm for homing.
                #
                if { !$armLoad } {
                    # If the arm is in anything but the Load position, the elevator could still be
                    # between slots and therefore the arm could collide with it while homing.
                    # 
                    error "gratingArm-check home: Arm not in Load position and Clear = $armClear: possible risk of collision with Tilt?  Please investigate and correct manually before proceeding."
                }

	    }
	    default {
		if { ![set ::bino::grating${which}TiltHomed] } {
		    error "grating$which: Cannot move arm if tilt not homed"
		} 

		# FB 1009: need to use actual TiltSlot here, not current, since 
		# current will not yet have been set if the Tilt is moved manually 
		# with Go button in bbx (see proc go in ../engui/axisbox.tcl).  
		# This fix allows the arm to approach the open position without complaining
		# that pins need to be unlocked.
		#
		#set slot [::bino::grating${which}-changer current]
		set slot [set ::bino::grating${which}TiltSlot]

		set pins 0

		switch $slot {
		    {} { 	error "grating$which: Cannot move arm when not at a slot" }

		    open {

			if { [set ::bino::grating${which}FrameDeployed] } {
			    error "grating$which: Cannot move arm when at open with frame on turntable"
			}

			# No frame on turntable: set pins to 1 to allow arm to move toward/away 
			# from open, because no FrameSense or pins to unlock.  For grating, FrameSense
			# and pin locking/unlocking are slot-specific, unlike mask and filter
			# which have one FrameSense and one pins locking mechanism, separate
			# from the slots.
			#
			set pins 1

		    }
		    default {

			puts "gratingArm-check slot switch default: slot = $slot, armClear = $armClear, where = $where, armName = $armName, armActual = $armActual"

			set pins [set ::bino::grating${which}${slot}PinsAreUnLocked]

			# FB 1048: only allow the arm to move between hold and select if the pins are LOCKED 
			#
			# BOZO DELETE: this was if { $armClear && ( $where eq "hold" || $where eq "select" ) } {}
			if { ($armName eq "select" &&  $where eq "hold" ) || ($armName eq "hold" && $where eq "select" ) } {
			    # ArmClear switch is tripped and arm is moving to select or hold position
			    #
			    #	set pins 1    ;# pins are locked, so allow the move
			    if { $pins } {
			        error "grating$which: Cannot move arm between hold and select unless pins for slot ${slot} are locked"
			    } else {
				set pins 1    ;# pins are locked, so allow the move
			    }
			} 

			if { [set ::bino::grating${which}FrameDeployed] && [set ::bino::grating${which}${slot}FrameSense] } {
			    error "grating$which: Cannot move arm if frame on turntable and frame in current slot"
			}
		    }
		}
		if { !$pins } {
		    error "grating$which: Cannot move arm if pins for $slot are locked : $pins"
		}
	    }
	}

	shim:next grating${which}Arm-check $where {*}$args
    }

    proc gratingTilt-check { which where args } {
        puts "in grating${which}Tilt-check: $where $args"

	if { [set ::bino::grating${which}AllPinsAreLocked] != 0xFF || \
	     [set ::bino::grating${which}AllPinsAreUnLocked] != 0 } {
	    error "grating$which: all pins must be locked to move tilt : [set ::bino::grating${which}AllPinsAreLocked] [set ::bino::grating${which}AllPinsAreUnLocked]"
	}

	set armClear [set ::bino::grating${which}ArmClear]
	set armLoad [set ::bino::grating${which}ArmLoad]

        switch $where {
            home {
                if { !$armLoad } {
                    # If the arm is in anything but the Load position, the elevator could still be
                    # between slots and therefore the arm could collide with it while homing.
                    #
                    error "gratingTilt-check home: Arm not in Load position and Clear = $armClear . Possible risk of collision with Tilt.  Please investigate and correct manually before proceeding."
                }
            }
            default {
                if { !$armClear && !$armLoad } {
	    	    error "grating$which: arm Load or Clear fiducial must be set to move Tilt"
                }

                if { ![set ::bino::grating${which}ArmHomed] } {
		    # OK to move Tilt if arm not homed as long as arm is in the Load position
		    #
		    if { !$armLoad } {
                        error "grating${which}Tilt-check $where: Cannot move elevator: arm not homed and not in Load position"
                    }
                } else {

		    # Arm is Homed, but do not move the Tilt if arm is in hold position, because in that 
		    # case the arm is actually touching the grating
		    #
		    switch [set ::bino::grating${which}ArmName] {
	    	    	load - select  { }
	    	    	default {
			    error "grating${which} Arm not in the load or select position"
	    		}
		    }
		}
            }
        }
	
	shim:next grating${which}Tilt-check  $where {*}$args
    }

    proc gratingArm { which where args } {

	puts "in proc gratingArm: $which $where $args"

        if { $where == "home" } {
           # Must do this check here before lookup, since can't lookup home position
           shim:next grating${which}Arm $where {*}$args
           return
        }

	set start [set ::bino::grating${which}ArmActual]	; # This logic tracks when gratings move into the beam
	set target [::lookup bino grating${which}Arm $where]
	
        changerArmPreMove grating${which} $where $start $target {*}args

        # Now actually do the move:
        #
    	shim:next grating${which}Arm $where {*}$args

        # Must use the same start and target for PostMove as PreMove:
        #
        changerArmPostMove grating${which} $where $start $target {*}args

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
		    ::bino::grating${which}-changer current open 
		}
	    }
	}
    }

