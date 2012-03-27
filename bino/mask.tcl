    # Mask changer assembly
    #
    changer create ::bino::mask-changer	bino mask /data/mmti/etc/bino/mask.state	\
	    -axes 	 { maskArm maskElev }					\
	    -subpins   { null { {} 2 } }


    msg_srvcoro PMACBINO mask-changer     { args } { ::bino::mask-changer	  {*}$args }
    msg_publish PMACBINO mask ::bino::mask

    proc ::mask          { args  } { error "cannot move mask axes together" }
    proc ::mask-check    { args  } { error "cannot move mask axes together" }

    shim maskArm-check { where args } {
	if { $::bino::maskPinsAreLocked || !$::bino::maskPinsAreUnLocked } {
	    error "cannot move mask arm when pins are locked"
	}

	shim:next maskArm-check $where {*}$args
    }

    shim maskArm { where args } {
	shim:next maskArm	$where {*}$args

	switch $where {
	    home {
		set ::bino::maskArmPLimPos 446
	    }
	}
    }

    shim maskElev-check { where args } {
	if { !$::bino::maskPinsAreLocked || $::bino::maskPinsAreUnLocked } {
	    error "cannot move mask elevator when pins are unlocked"
	}

	shim:next maskElev-check $where {*}$args
    }
