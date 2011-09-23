    # Filter changer assembly
    #
    changer create ::bino::filter-changer	bino filter /data/mmti/etc/bino/filter.state	\
	    -axes 	 { filterArmAxis filterElevAxis }


    msg_srvcoro PMACBINO filter-changer   { args } { ::bino::filter-changer	  {*}$args }
    msg_publish PMACBINO filter	::bino::filter


    shim ::filter          { args  } { error "cannot move filter axes together" }
    shim ::filter-check    { args  } { error "cannot move filter axes together" }

    shim filterArmAxis-check { where args } {
	if { $::bino::filterPinsAreLocked || !$::bino::filterPinsAreUnLocked } {
	    error "cannot move filter arm when pins are locked"
	}

	shim:next filterArmAxis-check  $where {*}$args
    }

    shim filterArmAxis { where args } {
	shim:next filterArmAxis $where {*}$args

	switch $where {
	    home {
		set ::bino::filterArmAxisPLimPos 446
	    }
	}
    }

    shim filterElevAxis-check { where args } {
	if { !$::bino::filterPinsAreLocked || $::bino::filterPinsAreUnLocked } {
	    error "cannot move filter elevator when pins are unlocked"
	}

	shim:next filterElevAxis-check  $where {*}$args
    }

    shim filterElevAxis { where args } {
	shim:next filterElevAxis  $where {*}$args
    }

