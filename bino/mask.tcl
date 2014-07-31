    # Mask changer assembly
    #
    # FB 1042: added checks to match those done for grating in grating.tcl, for maskArm-check
    # and maskElev-check

    changer create ::bino::mask-changer	bino mask /data/mmti/etc/bino/mask.current	\
	    -axes 	 { maskArm maskElev }						\
	    -subpins   { null { {} 3 } }


    msg_srvcoro PMACBINO mask-changer { args } { ::bino::mask-changer {*}$args }

    shim maskArm-check { where args } {
	puts "in shim maskArm-check: $where $args"

	set armClear [set ::bino::maskArmClear]
	set armLoad [set ::bino::maskArmLoad]
	set frameDeployed [set ::bino::maskFrameDeployed]
	set frameSense [set ::bino::maskFrameSense]
	set elevHomed [set ::bino::maskElevHomed]

	set slot [set ::bino::maskElevSlot]

	switch $where {
	    home {

		# The arm may only be homed from the Load position.
		# If arm is in Load position (fiducial switch set), it is safely out 
		# of the way of the elevator and can be homed, even if it is holding an item.
		# If the arm in the Load position, it is also out of the way of the SOG, so there
		# is no need to check that for homing.
		# Unlocking pins is not required to move the arm for homing.
		#
		if { !$armLoad } {
		    # If the arm is in anything but the Load position, the elevator could still be
		    # between slots and therefore the arm could collide with it while homing.
		    # 
		    error "maskArm-check home: Arm not in Load position and Clear = $armClear: possible risk of collision with elevator?  Please investigate and correct manually before proceeding."
		}

	    }
	    default {
		puts ""
		puts "maskArm-check default: where = $where"
		puts ""
		if { ![set ::bino::maskElevHomed] } {
	    	    error "maskArm-check: Cannot move arm if elevator not homed"
       		}

		# Arm may approach the open position w/o unlocking pins
		#
		if { $slot != "open" } {
		  if { $::bino::maskPinsAreLocked > 0 || $::bino::maskPinsAreUnLocked < 3 } {
	    	    error "maskArm-check: Cannot move mask arm when pins are locked : $::bino::maskPinsAreLocked : unlocked $::bino::maskPinsAreUnLocked"
		  }
		}

		# guideSXActual > 50 will also guarantee the SOG focus stage is out of the way
		#	
		if { !$::bino::guideSXHomed || $::bino::guideSXActual > 50 } {
	    	    ::bino::mask-changer pins lock        ;# FB 1030
	    	    error "maskArm-check: Cannot move mask arm with SOG in the way!"
 		}

	    	set start $::bino::maskArmActual
	    	set target [::lookup bino maskArm $where]

	    	if { $::bino::maskFrameSense && $target > $::bino::maskArmActual } {
	            ::bino::mask-changer pins lock        ;# FB 1030
		    error "maskArm-check: Cannot move arm towards elevator with frame in current slot"
	        }
	    }
	}

	shim:next maskArm-check $where {*}$args
    }

    shim maskArm { where args } {

	puts "in shim maskArm: $where $args"

	if { $where == "home" } {
	   # Must do this check here before lookup, since can't lookup home position
           shim:next maskArm $where {*}$args
           return
        }

	set start $::bino::maskArmActual			; # This logic tracks when masks move into the beam

	set target [::lookup bino maskArm $where]

	changerArmPreMove mask $where $start $target {*}args

	# Now actually do the move:
	#
	shim:next maskArm $where {*}$args

	# Must use the same start and target for PostMove as PreMove:
	#
	changerArmPostMove mask $where $start $target {*}args

	switch $where {
	    home {
		set ::bino::maskArmPLimPos 446
	    }
	}
    }

    shim maskElev-check { where args } {
	puts "in shim maskElev-check: $where $args"

	if { $::bino::maskPinsAreLocked < 3 || $::bino::maskPinsAreUnLocked > 0 } {
	    error "maskElev-check: Cannot move mask elevator when pins are unlocked"
	}

        set armClear [set ::bino::maskArmClear]
        set armLoad [set ::bino::maskArmLoad]

	switch $where {
	    home {
		if { !$armLoad } {
		    # If the arm is in anything but the Load position, the elevator could still be
		    # between slots and therefore the arm could collide with it while homing.
		    # 
		    error "maskElev-check home: Arm not in Load position and Clear = $armClear . Possible risk of collision with elevator.  Please investigate and correct manually before proceeding."
		} 
	    }
	    default {
        	if { !$armClear && !$armLoad } {
            	    error "maskElev-check: mask arm Load or Clear fiducial must be set"
        	}

		if { ![set ::bino::maskArmHomed] && !$armLoad } {
	    	    error "maskElev-check $where: Cannot move elevator: arm not homed and not in Load position"
       		}
	    }
	}

	shim:next maskElev-check $where {*}$args
    }

