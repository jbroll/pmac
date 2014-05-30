    # Filter changer assembly
    #
    changer create ::bino::filter-changer	bino filter /data/mmti/etc/bino/filter.current	\
	    -axes 	 { filterArm filterElev }						\
	    -subpins   { null { {} 1 } }


    msg_srvcoro PMACBINO filter-changer   { args } { ::bino::filter-changer	  {*}$args }

    shim filterArm-check { where args } {

        puts "in proc filterArm-check: $where $args"

	if { $::bino::filterPinsAreLocked || !$::bino::filterPinsAreUnLocked } {
	    error "Cannot move filter arm when pins are locked"
	}

        if { $where ne "home" } {
            set start $::bino::filterArmActual
            set target [::lookup bino filterArm $where]

            if { $::bino::filterFrameSense                \
              && $target > $::bino::filterArmActual } {
                ::bino::filter-changer pins lock        ;# FB 1030
                error "Cannot move arm towards elevator with frame in current slot"
            }
        }

	shim:next filterArm-check  $where {*}$args
    }

    shim filterArm { where args } {

        puts "in proc filterArm: $where $args"

        if { $where == "home" } {
           # Must do this check here before lookup, since can't lookup home position
           shim:next filterArm $where {*}$args
           return
        }

	set start $::bino::filterArmActual			; # This logic tracks when filters move into the beam
	set target [::lookup bino filterArm $where]

	changerArmPreMove filter $where $start $target {*}args

	# Now actually do the move:
	#
	shim:next filterArm $where {*}$args

        # Must use the same start and target for PostMove as PreMove:
        #
        changerArmPostMove filter $where $start $target {*}args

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

