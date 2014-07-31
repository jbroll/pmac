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

        set armClear [set ::bino::filterArmClear]
        set armLoad [set ::bino::filterArmLoad]

	set slot [set ::bino::filterElevSlot]

        switch $where {

            home {

                # The arm may only be homed from the Load position.
                # If arm is in Load position (fiducial switch set), it is safely out 
                # of the way of the elevator and can be homed, even if it is holding an item.
                # Unlocking pins is not required to move the arm for homing.
                #
                if { !$armLoad } {
                    # If the arm is in anything but the Load position, the elevator could still be
                    # between slots and therefore the arm could collide with it while homing.
                    # 
                    error "filterArm-check home: Arm not in Load position and Clear = $armClear: possible risk of collision with elevator?  Please investigate and correct manually before proceeding."
                }

            }
            default {
                if { ![set ::bino::filterElevHomed] } {
                    error "filterArm-check: Cannot move arm if elevator not homed"
                }

                # Arm may approach the open position w/o unlocking pins

                if { $slot != "open" } {
		  if { $::bino::filterPinsAreLocked || !$::bino::filterPinsAreUnLocked } {
	    	    error "filterArm-check: Cannot move filter arm when pins are locked"
		  }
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
        puts "in shim filterElev-check: $where $args"

	if { !$::bino::filterPinsAreLocked || $::bino::filterPinsAreUnLocked } {
	    error "filterElev-check: Cannot move filter elevator when pins are unlocked"
	}

	set armClear [set ::bino::filterArmClear]
	set armLoad [set ::bino::filterArmLoad]

        switch $where {
            home {
                if { !$armLoad } {
                    # If the arm is in anything but the Load position, the elevator could still be
                    # between slots and therefore the arm could collide with it while homing.
                    # 
                    error "filterElev-check home: Arm not in Load position and Clear = $armClear . Possible risk of collision with elevator.  Please investigate and correct manually before proceeding."
                }
            }
            default {
                if { !$armClear && !$armLoad } {
                    error "filterElev-check: filter arm Load or Clear fiducial must be set"
                }

                if { ![set ::bino::filterArmHomed] && !$armLoad } {
                    error "filterElev-check $where: Cannot move elevator: arm not homed and not in Load position"
                }
            }
        }
	shim:next filterElev-check  $where {*}$args
    }

    shim filterElev { where args } {
	shim:next filterElev  $where {*}$args
    }

