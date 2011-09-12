    # Grating changer assembly
    #
    changer create ::bino::grating1-changer bino grating1 /data/mmti/etc/bino/grating1.state\
	    -axes 	 { grating1ArmAxis grating1TiltAxis }					\
	    -subpins { current { slot1 3 slot2 3 slot3 3 slot4 3 } }			\
	    -hold 1

    changer create ::bino::grating2-changer bino grating2 /data/mmti/etc/bino/grating2.state\
	    -axes 	 { grating2ArmAxis grating2TiltAxis }					\
	    -subpins { current { slot1 3 slot2 3 slot3 3 slot4 3 } }			\
	    -hold 1

    msg_srvcoro PMACBINO grating1-changer { args } { ::bino::grating1-changer {*}$args }
    msg_srvcoro PMACBINO grating2-changer { args } { ::bino::grating2-changer {*}$args }

    msg_publish PMACBINO  grating1	::bino::grating1
    msg_publish PMACBINO  grating2	::bino::grating2

    rename grating1ArmAxis  	     _grating1ArmAxis
    rename grating2ArmAxis  	     _grating2ArmAxis
    rename grating1ArmAxis-check  	     _grating1ArmAxis-check
    rename grating2ArmAxis-check  	     _grating2ArmAxis-check

    proc   grating1ArmAxis        { args } { gratingArmAxis        1 {*}$args }
    proc   grating2ArmAxis        { args } { gratingArmAxis        2 {*}$args }
    proc   grating1ArmAxis-check  { args } { gratingArmAxis-check  1 {*}$args }
    proc   grating2ArmAxis-check  { args } { gratingArmAxis-check  2 {*}$args }

    rename grating1TiltAxis 	     _grating1TiltAxis
    rename grating2TiltAxis 	     _grating2TiltAxis
    rename grating1TiltAxis-check 	     _grating1TiltAxis-check
    rename grating2TiltAxis-check 	     _grating2TiltAxis-check

    proc   grating1TiltAxis       { args } { gratingTiltAxis       1 {*}$args }
    proc   grating2TiltAxis       { args } { gratingTiltAxis       2 {*}$args }
    proc   grating1TiltAxis-check { args } { gratingTiltAxis-check 1 {*}$args }
    proc   grating2TiltAxis-check { args } { gratingTiltAxis-check 2 {*}$args }

    proc gratingArmAxis-check { which where args } {
	set enga [set ::bino::grating${which}ArmAxisEngage]

	switch { $where } {
	    home {
		if { $enga } {
		    if { ![set ::bino::grating${which}TiltAxisHomed] } {
			error "grating$which: Engaged flag is set cannot home arm"
		    } else {
			grating${which}Tilt empty
		    }
		}
	    }
	    default {
		if { ![set ::bino::grating${which}TiltAxisHomed] } {
		    error "grating$which: Cannot move arm if tilt not homed"
		} 

		set slot [set ::bino::grating${which}TiltAxisName]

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
	_grating${which}ArmAxis-check $where {*}$args
    }

    proc gratingTiltAxis-check { which where args } {
	set enga [set ::bino::grating${which}ArmAxisEngage]
	set load [set ::bino::grating${which}ArmAxisLoad]

	if { !$enga && !$load } {
	    error "grating$which: arm load or engage fiducial must be set"
	}

	switch [set ::bino::grating${which}ArmAxisName] {
	    operate - select  { }
	    default {
		error "grating${which} Arm not in the operate or select position"
	    }
	}
	
	if { [set ::bino::grating${which}AllPinsAreLocked] } {
	    error "grating$which: all pins must be locked to move tilt"
	}

	_grating${which}TiltAxis-check  $where {*}$args
    }

    proc gratingArmAxis { which where args } {
    	_grating${which}ArmAxis $where {*}$args

	switch $where {
	    home {
		set ::bino::grating${which}ArmAxisPLimPos 501.25
	    }
	}
    }
    proc gratingTiltAxis { which where args } {
	_grating${which}TiltAxis $where {*}$args

	switch $where {
	    home {
		set frame [set ::bino::grating${which}FrameDeployed]

		if { !$frame } { 
		    ::bino::grating${which}-changer current empty
		}
	    }
	}
    }
