    # Filter changer assembly
    #
    changer create ::bino::filter-changer	bino filter /data/mmti/etc/bino/filter.state	\
	    -axes 	 { filterArm filterElev }


    msg_srvcoro PMACBINO filter-changer   { args } { ::bino::filter-changer	  {*}$args }
    msg_publish PMACBINO filter	::bino::filter


    shim ::filter          { args  } { error "cannot move filter axes together" }
    shim ::filter-check    { args  } { error "cannot move filter axes together" }

    shim filterArm-check { where args } {
	if { $::bino::filterPinsAreLocked || !$::bino::filterPinsAreUnLocked } {
	    error "cannot move filter arm when pins are locked"
	}

	shim:next filterArm-check  $where {*}$args
    }

    shim filterArm { where args } {
	shim:next filterArm $where {*}$args

	switch $where {
	    home {
		set ::bino::filterArmPLimPos 446
	    }
	}
    }

    shim filterElev-check { where args } {
	if { !$::bino::filterPinsAreLocked || $::bino::filterPinsAreUnLocked } {
	    error "cannot move filter elevator when pins are unlocked"
	}

	shim:next filterElev-check  $where {*}$args
    }

    shim filterElev { where args } {
	shim:next filterElev  $where {*}$args
    }

