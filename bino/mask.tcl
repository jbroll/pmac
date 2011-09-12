    # Mask changer assembly
    #
    changer create ::bino::mask-changer	bino mask /data/mmti/etc/bino/mask.state	\
	    -axes 	 { maskArmAxis maskElevAxis }					\
	    -subpins   { null { {} 2 } }


    msg_srvcoro PMACBINO mask-changer     { args } { ::bino::mask-changer	  {*}$args }
    msg_publish PMACBINO mask ::bino::mask

    rename mask         	     {}
    rename maskArmAxis  	     _maskArmAxis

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
		set ::bino::maskArmAxisPLimPos 446
	    }
	}
    }

    proc maskElevAxis-check { where args } {
	if { !$::bino::maskPinsAreLocked || $::bino::maskPinsAreUnLocked } {
	    error "cannot move mask elevator when pins are unlocked"
	}

	_maskElevAxis-check  $where {*}$args
    }
