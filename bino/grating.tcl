    # Grating changer assembly
    #
    changer create ::bino::grating1-changer bino grating1 /data/mmti/etc/bino/grating1.state\
	    -axes 	 { grating1Arm grating1Tilt }					\
	    -subpins { current { slot1 3 slot2 3 slot3 3 slot4 3 } }			\
	    -hold 1

    changer create ::bino::grating2-changer bino grating2 /data/mmti/etc/bino/grating2.state\
	    -axes 	 { grating2Arm grating2Tilt }					\
	    -subpins { current { slot1 3 slot2 3 slot3 3 slot4 3 } }			\
	    -hold 1

    msg_srvcoro PMACBINO grating1-changer { args } { ::bino::grating1-changer {*}$args }
    msg_srvcoro PMACBINO grating2-changer { args } { ::bino::grating2-changer {*}$args }

    msg_publish PMACBINO  grating1	::bino::grating1
    msg_publish PMACBINO  grating2	::bino::grating2

    rename grating1Arm  	     _grating1Arm
    rename grating2Arm  	     _grating2Arm
    rename grating1Arm-check  	     _grating1Arm-check
    rename grating2Arm-check  	     _grating2Arm-check

    proc   grating1Arm        { args } { gratingArm        1 {*}$args }
    proc   grating2Arm        { args } { gratingArm        2 {*}$args }
    proc   grating1Arm-check  { args } { gratingArm-check  1 {*}$args }
    proc   grating2Arm-check  { args } { gratingArm-check  2 {*}$args }

    rename grating1Tilt 	     _grating1Tilt
    rename grating2Tilt 	     _grating2Tilt
    rename grating1Tilt-check 	     _grating1Tilt-check
    rename grating2Tilt-check 	     _grating2Tilt-check

    proc   grating1Tilt       { args } { gratingTilt       1 {*}$args }
    proc   grating2Tilt       { args } { gratingTilt       2 {*}$args }
    proc   grating1Tilt-check { args } { gratingTilt-check 1 {*}$args }
    proc   grating2Tilt-check { args } { gratingTilt-check 2 {*}$args }

    proc gratingArm-check { which where args } {
	set enga [set ::bino::grating${which}ArmEngage]

	switch { $where } {
	    home {
		if { $enga } {
		    if { ![set ::bino::grating${which}TiltHomed] } {
			error "grating$which: Engaged flag is set cannot home arm"
		    } else {
			grating${which}Tilt empty
		    }
		}
	    }
	    default {
		if { ![set ::bino::grating${which}TiltHomed] } {
		    error "grating$which: Cannot move arm if tilt not homed"
		} 

		set slot [set ::bino::grating${which}TiltName]

		switch $slot {
		    {} { 	error "grating$which: Cannot move arm when not at a slot" }

		    empty   {
			set pins 0

			if { [set ::bino::grating${which}FrameDeployed] } {
			    error "grating$which: Cannot move arm when at empty with frame on turntable"
			}
		    }
		    default {
			if { $enga && ( $where eq "hold" || $where eq "select" ) } {
			    set pins 0
			} else {
			    set pins [set ::bino::grating${which}${slot}PinsAreLocked]
			}

			if { [set ::bino::grating${which}FrameDeployed] && [set ::bino::grating${which}${slot}Frame] } {
			    error "grating$which: Cannot move arm if frame on turntable and frame in current slot"
			}
		    }
		}
		if { $pins } {
		    error "grating$which: Cannot move arm if pins for [grating${which}-changer current] are not unlocked"
		}
	    }
	}
	_grating${which}Arm-check $where {*}$args
    }

    proc gratingTilt-check { which where args } {
	set enga [set ::bino::grating${which}ArmEngage]
	set load [set ::bino::grating${which}ArmLoad]

	if { !$enga && !$load } {
	    error "grating$which: arm load or engage fiducial must be set"
	}

	switch [set ::bino::grating${which}ArmName] {
	    operate - select  { }
	    default {
		error "grating${which} Arm not in the operate or select position"
	    }
	}
	
	if { [set ::bino::grating${which}AllPinsAreLocked] != 0xFF } {
	    error "grating$which: all pins must be locked to move tilt : [set ::bino::grating${which}AllPinsAreLocked]"
	}

	_grating${which}Tilt-check  $where {*}$args
    }

    proc gratingArm { which where args } {
    	_grating${which}Arm $where {*}$args

	switch $where {
	    home {
		set ::bino::grating${which}ArmPLimPos 501.25
	    }
	}
    }
    proc gratingTilt { which where args } {
	_grating${which}Tilt $where {*}$args

	switch $where {
	    home {
		set frame [set ::bino::grating${which}FrameDeployed]

		if { !$frame } { 
		    ::bino::grating${which}-changer current empty
		}
	    }
	}
    }
