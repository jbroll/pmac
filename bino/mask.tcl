    # Mask changer assembly
    #
    changer create ::bino::mask-changer	bino mask /data/mmti/etc/bino/mask.state	\
	    -axes 	 { maskArm maskElev }						\
	    -subpins   { null { {} 3 } }


    msg_srvcoro PMACBINO mask-changer { args } { ::bino::mask-changer {*}$args }
    msg_publish PMACBINO mask ::bino::mask
    msg_publish PMACBINO maskSelected ::bino::maskSelected

    proc ::mask          { args  } { error "cannot move mask axes together" }
    proc ::mask-check    { args  } { error "cannot move mask axes together" }

    shim maskArm-check { where args } {

	if { $::bino::maskPinsAreLocked > 0 || $::bino::maskPinsAreUnLocked < 3 } {
	    error "cannot move mask arm when pins are locked : $::bino::maskPinsAreLocked : unlocked $::bino::maskPinsAreUnLocked"
	}

	if { !$::bino::guideSXHomed || $::bino::guideSXActual > 50 } {
	    error "cannot move mask arm with SOG in the way!"
 	}

	if { $where ne "home" } {
	    set start $::bino::maskArmActual
	    set target [::lookup bino maskArm $where]

	    if { $::bino::maskFrameSense		\
	      && $target > $::bino::maskArmActual } {
		error "Cannot move arm towards elevator with frame in current slot"
	    }
	}

	shim:next maskArm-check $where {*}$args
    }

    shim maskArm { where args } {
	if { $where == "home" } {
	    shim:next maskArm $where {*}$args
	    return
	}

	set start $::bino::maskArmActual			; # This logic tracks when masks move into the beam
	set target [::lookup bino maskArm $where]

	if { $::bino::maskFrameSense		\
	  && $::bino::maskArmClear		\
	  && $target < $::bino::maskArmActual } {
	    set ::bino::maskSelected $::bino::maskElevName
	}

	if { $target > $::bino::maskArmActual && $::bino::maskElevName eq "empty" } {
	    # Moving towards Elevator and Elevator is in empty positon i: FAIL
	    #	
	    error "Cannot move towards elevator when not at a real slot"
	}

	shim:next maskArm $where {*}$args

#	if {!$::bino::maskFrameSense 		\
#	  && $::bino::maskArmClear		\
#	  && $target > $start } {
#	    if { $::bino::maskSelected ne {} } {
#		if { $::bino::maskSelected ne $::bino::maskElevName } {
#		    ::lookupRemap bino maskElev $::bino::maskSelected $::bino::maskElevSlot
#		    ::bino::mask-changer write-tags 
#		}
#
#		set ::bino::maskSelected {}
#	    }
#	}

	switch $where {
	    home {
		set ::bino::maskArmPLimPos 446
	    }
	}
    }

    shim maskElev-check { where args } {

	if { $::bino::maskPinsAreLocked < 3 || $::bino::maskPinsAreUnLocked > 0 } {
		error "cannot move mask elevator when pins are unlocked"
	}

	shim:next maskElev-check $where {*}$args
    }

