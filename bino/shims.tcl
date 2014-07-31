
# shims.tcl: Collection of general shims and of shims and procs for coordinate systems 
# that don't need any other specific code to merit their own file.

# Any safety checks here must error out; do not just return 0.

# shim for instrument-specific check process:
#
shim bino-check {} {
#    puts "IN SHIM bino-check"
    if { !$::bino::Safe2Move } { error "Safe2Move not set?" }
    if { !$::bino::EncoderOK } { error "EncoderOK not set?" }

    # Check for unlikely but weird and crippling hardware states.
    # PMAC will check for both + and - limit switches tripped and unhome the axis.
    #
    foreach changer { mask filter grating1 grating2 } {
        if { [set ::bino::${changer}ArmClear] && [set ::bino::${changer}ArmLoad] } {
	    error "$changer Arm appears to be in both the Load and Clear positions.  Please investigate."
	}

	# FrameDeployed and FrameSense can easily both be set, as the arm with an 
	# item deployed can easily be facing an occupied slot, so don't complain about that.
    }

    return [shim:next bino-check]
}

# FB 1031: general error checks applicable to all changer arms, 
# to be called by $axisArm proc in $axis.tcl, before and after 
# actual move.
#
proc changerArmPreMove { which where start target args } {

	# "which" here is the type of changer, e.g. grating1, grating2, mask, or filter

	# DEBUG puts "In changerArmPreMove which = $which, where = $where, start = $start, target = $target ..."

	if { ![string compare -nocase -length 7 ${which} "grating"] } {
	    set isGrating 1
	    set slot [::bino::${which}-changer current]
            upvar ::bino::${which}TiltName ElevName
	} else {
	    set isGrating 0
	    set slot {}
            upvar ::bino::${which}ElevName ElevName
	}

        upvar ::bino::${which}${slot}FrameSense  FrameSense              
        upvar ::bino::${which}FrameDeployed 	 FrameDeployed
        upvar ::bino::${which}ArmClear           ArmClear
        upvar ::bino::${which}ArmActual          ArmActual
        upvar ::bino::${which}Selected           Selected

	# DEBUG puts "changerArmPreMove: target = $target, ArmActual = $ArmActual, FrameDeployed = $FrameDeployed, ElevName = $ElevName, ArmClear = $ArmClear, FrameSense = $FrameSense"

        if { $target > $ArmActual && $FrameDeployed && $ElevName eq "open" } {
            # Moving towards changer with a filter, and changer is in open position: FAIL     FB 1011
            #
            ::bino::${which}-changer pins lock        ;# FB 1030
            error "Cannot move arm with item towards changer when not at a real slot"
        }

	# FB 1045: if this is a grating, don't set gratingNSelected if grating arm going to select position

        if { (!$isGrating || ($isGrating && $where != "select")) && $FrameSense && $ArmClear && $target < $ArmActual } {
            set ::bino::${which}Selected $ElevName
	    # DEBUG puts "${which}Selected set to [set ::bino::${which}Selected]; target $target < ArmActual $ArmActual ."
        }

	# DEBUG puts "Done changerArmPreMove; ${which}Selected = [set ::bino::${which}Selected] ."

}

proc changerArmPostMove { which where start target args } {

	# DEBUG puts "In changerArmPostMove which = $which, where = $where, start = $start, target = $target ..."

	if { ![string compare -nocase -length 7 ${which} "grating"] } {
	    set slot [::bino::${which}-changer current]
	    set Elev ${which}Tilt
            upvar ::bino::${which}TiltName ElevName
            upvar ::bino::${which}TiltSlot ElevSlot
	} else {
	    set slot {}
	    set Elev ${which}Elev
            upvar ::bino::${which}ElevName ElevName
            upvar ::bino::${which}ElevSlot ElevSlot
	}

        upvar ::bino::${which}${slot}FrameSense  FrameSense              
        upvar ::bino::${which}FrameDeployed 	 FrameDeployed
        upvar ::bino::${which}ArmClear           ArmClear
        upvar ::bino::${which}ArmActual          ArmActual
        upvar ::bino::${which}Selected           Selected

	# DEBUG puts "changerArmPostMove: target = $target, ArmActual = $ArmActual, FrameDeployed = $FrameDeployed, ElevName = $ElevName, ArmClear = $ArmClear, FrameSense = $FrameSense, Selected = $Selected"

        # Rewrite the <axis>_tag.tab file if we are putting a different item in a slot from the item that
        # was there previously.  This tag file is the ONLY record of which item is in which changer 
        # slot; there is no way to identify the items from the hardware.
        #
        # This checks if there's not a mask in the slot, if the arm is in the select position, and 
        # if the requested move was toward the elevator/tilt from the start position.  If these
        # conditions are met, write out the tag.tab file if maskSelected does not match the mask elevator
        # (slot) name.
        # 
        # BOZO: this does seem to work properly, but how can the arm be in the select position, with 
        # a mask selected, without maskFrameSense being on, and after the move?

	if { !$FrameSense && $ArmClear && $target > $start } {
            if { $Selected ne {} } {
                if { $Selected ne $ElevName } {
                    ::lookupRemap bino $Elev $Selected $ElevSlot
                    ::bino::${which}-changer write-tags
                }

                # BOZO: this works, but why set maskSelected to blank here?  
		# Isn't there still a mask attached to the arm # at this point? 
		#
                set ::bino::${which}Selected {}
	        # DEBUG puts "${which}Selected set to BLANK; target $target > start $start "
            }
        }

	# DEBUG puts "Done changerArmPostMove; ${which}Selected = [set ::bino::${which}Selected] ."
}

# shim for SOG guider X axis
#
shim guideSX-check { where args } {

    switch $where {
     home {

	# If the arm isn't safely out of the way in the Load or Clear position, do not home to plus limit
	# Note the arm doesn't have to be homed for us to know that it is safely in the Load or Clear pos

	if { $::bino::maskArmClear || $::bino::maskArmLoad } {
		set ::bino::guideSXHomeToPLimit 1
	} else { 
		set ::bino::guideSXHomeToPLimit 0
	}

     }

     default { 

	if { !$::bino::maskArmHomed } { 
	    error "cannot move SOG X : maskArm not homed" 
	} else {
	    if { !$::bino::maskArmClear && !$::bino::maskArmLoad } {
	        error "cannot move SOG X : maskArm not at Load or Clear" 
	    }
	}
     }
    }

    # FB 1049: -check shims must return a value if they don't error
    shim:next guideSX-check  $where {*}$args
}

