    # Mask changer assembly
    #
    changer create ::bino::mask-changer	bino mask /data/mmti/etc/bino/mask.current	\
	    -axes 	 { maskArm maskElev }						\
	    -subpins   { null { {} 3 } }


    msg_srvcoro PMACBINO mask-changer { args } { ::bino::mask-changer {*}$args }

    # mask and maskSelected are PMACBINO variables that give info about the changer
    # object, not about the hardware; so are published here.
    # BOZO: move to changer.tcl.
    # 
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

	# DEBUG 
	if { 0 } {
	    puts ""
	    puts "shim maskArm 1: maskFrameSense = $::bino::maskFrameSense, maskArmClear = $::bino::maskArmClear,"
	    puts "                maskSelected = $::bino::maskSelected, maskArmLoad = $::bino::maskArmLoad,"
	    puts "                maskElevName = $::bino::maskElevName, maskElevSlot = $::bino::maskElevSlot,"
	    puts "                maskArmActual = $::bino::maskArmActual, start = $start, target = $target"
	    puts "                mask (Current) = $::bino::mask"
	    puts ""
	}

	# BOZO Make these generic and move them to method arm of changer.tcl?

	if { $target > $::bino::maskArmActual && $::bino::maskFrameDeployed && $::bino::maskElevName eq "empty" } {
	    # Moving arm towards Elevator with a mask, with Elevator in empty position: FAIL (FB 1011)
	    #	
	    error "Cannot move arm with item towards changer when not at a real slot"
	}

	# Set maskSelected if there's a mask in the slot, the arm is in the select position, and the 
	# requested move is away from the select position (i.e. toward load)
	#
	if { $::bino::maskFrameSense		\
	  && $::bino::maskArmClear		\
	  && $target < $::bino::maskArmActual } {
	    # DEBUG puts "*** shim maskArm setting maskSelected to maskElevName ($::bino::maskElevName)"
	    set ::bino::maskSelected $::bino::maskElevName
	}

	# Now actually do the move:
	#
	shim:next maskArm $where {*}$args

	# DEBUG 
	if { 0 } {

	    puts ""
	    puts "shim maskArm 2: maskFrameSense = $::bino::maskFrameSense, maskArmClear = $::bino::maskArmClear,"
	    puts "                maskSelected = $::bino::maskSelected, maskArmLoad = $::bino::maskArmLoad,"
	    puts "                maskElevName = $::bino::maskElevName, maskElevSlot = $::bino::maskElevSlot,"
	    puts "                maskArmActual = $::bino::maskArmActual, start = $start, target = $target"
	    puts "                mask (Current) = $::bino::mask"
	    puts ""
	}

	# FB 950: this block of code was commented out to avoid "permission denied" errors on chomp
	# Rewrite the <axis>_tag.tab file if we are putting a different item in a slot from the item that
	# was there previously.  This tag file is the ONLY record of which item is in which changer 
	# slot; there is no way to identify the items from the hardware.
	#
	# This checks if there's not a mask in the slot, if the arm is in the select position, and 
	# if the requested move was toward the elevator/tilt from the start position.  If these
	# conditions are met, write out the tag.tab file if maskSelected does not match the mask elevator
	# (slot) name.
	# 
	# BOZO: this does seem to work properly, but how can the arm be in the select position, with 
	# a mask selected, without maskFrameSense being on, and after the move?

	if {!$::bino::maskFrameSense 		\
	  && $::bino::maskArmClear		\
	  && $target > $start } {
	    if { $::bino::maskSelected ne {} } {
		if { $::bino::maskSelected ne $::bino::maskElevName } {
		    ::lookupRemap bino maskElev $::bino::maskSelected $::bino::maskElevSlot
		    ::bino::mask-changer write-tags 
		}

		# DEBUG puts "maskArm setting maskSelected to nothing"
		# BOZO: and why set maskSelected to blank here?  Isn't there still a mask attached to the arm
		# at this point?
		set ::bino::maskSelected {}
	    }
	}

	# DEBUG puts "                mask (Current) 3 = $::bino::mask"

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

