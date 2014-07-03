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

	set slot [set ::bino::maskElevSlot]

	switch $where {
	    home {

                if { ![set ::bino::maskElevHomed] } {
                    error "maskArm-check: mask Elev is not homed; cannot home arm"
                } else {
                    if { $armClear || $armLoad } {
                        # Elev is homed and Arm is safely in Clear or Load pos; move Elev to open slot
                        maskElev open 
                    }
                }

	    }
	    default {
		if { ![set ::bino::maskElevHomed] } {
	    	    error "maskArm-check: Cannot move arm if elevator not homed"
       		}

		# Arm may approach the open position w/o unlocking pins

		if { $slot != "open" } {
		  if { $::bino::maskPinsAreLocked > 0 || $::bino::maskPinsAreUnLocked < 3 } {
	    	    error "maskArm-check: Cannot move mask arm when pins are locked : $::bino::maskPinsAreLocked : unlocked $::bino::maskPinsAreUnLocked"
		  }
		}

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

	# BOZO: FB 996: can't truly safely move elevator unless arm is homed?

        set enga [set ::bino::maskArmClear]
        set load [set ::bino::maskArmLoad]

        if { !$enga && !$load } {
            error "maskElev-check: mask arm Load or Clear fiducial must be set"
        }

	if { $::bino::maskPinsAreLocked < 3 || $::bino::maskPinsAreUnLocked > 0 } {
	    error "maskElev-check: Cannot move mask elevator when pins are unlocked"
	}

	shim:next maskElev-check $where {*}$args
    }

