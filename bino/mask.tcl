    # Mask changer assembly
    #
    changer create ::bino::mask-changer	bino mask /data/mmti/etc/bino/mask.state	\
	    -axes 	 { maskArm maskElev }					\
	    -subpins   { null { {} 2 } }


    msg_srvcoro PMACBINO mask-changer     { args } { ::bino::mask-changer	  {*}$args }
    msg_publish PMACBINO mask ::bino::mask

    rename mask         	     {}
    rename maskArm  	     _maskArm

    rename mask-check            {}
    rename maskArm-check     _maskArm-check
    rename maskElev-check    _maskElev-check

    proc ::mask          { args  } { error "cannot move mask axes together" }
    proc ::mask-check    { args  } { error "cannot move mask axes together" }

    proc maskArm-check { where args } {
	if { $::bino::maskPinsAreLocked || !$::bino::maskPinsAreUnLocked } {
	    error "cannot move mask arm when pins are locked"
	}

	_maskArm-check  $where {*}$args
    }

    proc maskArm { where args } {
	_maskArm	$where {*}$args

	switch $where {
	    home {
		set ::bino::maskArmPLimPos 446
	    }
	}
    }

    proc maskElev-check { where args } {
	if { !$::bino::maskPinsAreLocked || $::bino::maskPinsAreUnLocked } {
	    error "cannot move mask elevator when pins are unlocked"
	}

	_maskElev-check  $where {*}$args
    }
