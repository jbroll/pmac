    # Filter changer assembly
    #
    changer create ::bino::filter-changer	bino filter /data/mmti/etc/bino/filter.current	\
	    -axes 	 { filterArm filterElev }						\
	    -subpins   { null { {} 1 } }


    msg_srvcoro PMACBINO filter-changer   { args } { ::bino::filter-changer	  {*}$args }
    msg_publish PMACBINO filter	::bino::filter
    msg_publish PMACBINO filterSelected ::bino::filterSelected


    shim ::filter          { args  } { error "cannot move filter axes together" }
    shim ::filter-check    { args  } { error "cannot move filter axes together" }

    shim filterArm-check { where args } {
	if { $::bino::filterPinsAreLocked || !$::bino::filterPinsAreUnLocked } {
	    error "cannot move filter arm when pins are locked"
	}

	shim:next filterArm-check  $where {*}$args
    }

    shim filterArm { where args } {

	# 16 Jan 2014: AHM Added this check to match shim maskArm code in mask.tcl; otherwise 
	# get "filterArm has no position named home" when try to home filter Arm

        if { $where == "home" } {
            shim:next filterArm $where {*}$args
            return
        }

	set start $::bino::filterArmActual			; # This logic tracks when filters move into the beam
	set target [::lookup bino filterArm $where]

        if { $target > $::bino::filterArmActual && $::bino::filterFrameDeployed && $::bino::filterElevName eq "empty" } {
            # Moving towards changer with a filter, and changer is in empty position: FAIL     FB 1011
            #
            error "Cannot move arm with item towards changer when not at a real slot"
        }

	if { $::bino::filterFrameSense		\
	  && $::bino::filterArmClear		\
	  && $target < $::bino::filterArmActual } {
	    set ::bino::filterSelected $::bino::filterElevName
	}

	shim:next filterArm $where {*}$args

	if {!$::bino::filterFrameSense 		\
	  && $::bino::filterArmClear		\
	  && $target > $start } {
	    if { $::bino::filterSelected ne {} } {
		if { $::bino::filterSelected ne $::bino::filterElevName } {
		    ::lookupRemap bino filterElev $::bino::filterSelected $::bino::filterElevSlot
		    ::bino::filter-changer write-tags 
		}

		set ::bino::filterSelected {}
	    }
	}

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

