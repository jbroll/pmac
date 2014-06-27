    # Filter changer assembly
    #
    # FB 1042: added checks to match those done for grating in grating.tcl, for filterArm-check
    # and filterElev-check

    changer create ::bino::filter-changer	bino filter /data/mmti/etc/bino/filter.current	\
	    -axes 	 { filterArm filterElev }						\
	    -subpins   { null { {} 1 } }


    msg_srvcoro PMACBINO filter-changer   { args } { ::bino::filter-changer	  {*}$args }

    shim filterArm-check { where args } {

        puts "in proc filterArm-check: $where $args"

        # BOZO: remove this if it's not needed as a check for homing; here for safety until BOZO in 
        # home section are resolved

	if { $::bino::filterPinsAreLocked || !$::bino::filterPinsAreUnLocked } {
	    error "filterArm-check: Cannot move filter arm when pins are locked"
	}

        set enga [set ::bino::filterArmClear]

        # BOZO: make sure get any changes made to the home section below from grating.tcl

        switch $where {
            home {
                if { $enga } {
                    if { ![set ::bino::filterElevHomed] } {
                        error "filterArm-check: Clear flag is set but Tilt is not homed; cannot home arm"
                    } else {
                        filterElev open 
                    }
                }
            }
            default {
                if { ![set ::bino::filterElevHomed] } {
                    error "filterArm-check: Cannot move arm if elevator not homed"
                }

		if { $::bino::filterPinsAreLocked || !$::bino::filterPinsAreUnLocked } {
	    	    error "filterArm-check: Cannot move filter arm when pins are locked"
		}

            	set start $::bino::filterArmActual
                set target [::lookup bino filterArm $where]

            	if { $::bino::filterFrameSense && $target > $::bino::filterArmActual } {
		    ::bino::filter-changer pins lock        ;# FB 1030
                    error "filterArm-check: Cannot move arm towards elevator with frame in current slot"
		}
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

        set enga [set ::bino::filterArmClear]
        set load [set ::bino::filterArmLoad]

        if { !$enga && !$load } {
            error "filterElev-check: filter arm Load or Clear fiducial must be set"
        }

	if { !$::bino::filterPinsAreLocked || $::bino::filterPinsAreUnLocked } {
	    error "filterElev-check: Cannot move filter elevator when pins are unlocked"
	}

	shim:next filterElev-check  $where {*}$args
    }

    shim filterElev { where args } {
	shim:next filterElev  $where {*}$args
    }

