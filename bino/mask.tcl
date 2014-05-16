    # Mask changer assembly
    #
    changer create ::bino::mask-changer	bino mask /data/mmti/etc/bino/mask.current	\
	    -axes 	 { maskArm maskElev }						\
	    -subpins   { null { {} 3 } }


    msg_srvcoro PMACBINO mask-changer { args } { ::bino::mask-changer {*}$args }

    shim maskArm-check { where args } {
	puts "--------Calling shim maskArm-check"

	if { $::bino::maskPinsAreLocked > 0 || $::bino::maskPinsAreUnLocked < 3 } {
	    error "Cannot move mask arm when pins are locked : $::bino::maskPinsAreLocked : unlocked $::bino::maskPinsAreUnLocked"
	}

	if { !$::bino::guideSXHomed || $::bino::guideSXActual > 50 } {
	    ::bino::mask-changer pins lock        ;# FB 1030
	    error "Cannot move mask arm with SOG in the way!"
 	}

	if { $where ne "home" } {
	    set start $::bino::maskArmActual
	    set target [::lookup bino maskArm $where]

	    if { $::bino::maskFrameSense		\
	      && $target > $::bino::maskArmActual } {
	        ::bino::mask-changer pins lock        ;# FB 1030
		error "Cannot move arm towards elevator with frame in current slot"
	    }
	}

	shim:next maskArm-check $where {*}$args
    }

    shim maskArm { where args } {

	puts "--------Calling shim maskArm"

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
	puts "--------Calling shim maskElev-check"

	if { $::bino::maskPinsAreLocked < 3 || $::bino::maskPinsAreUnLocked > 0 } {
		error "cannot move mask elevator when pins are unlocked"
	}

	shim:next maskElev-check $where {*}$args
    }

