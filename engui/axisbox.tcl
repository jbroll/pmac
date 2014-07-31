
set StatusBits { PLimit MLimit Moving OLop VelZero StopLim AmpEnbl AmpFault FolErr InPos }

array set StatusBitHints {
	PLimit	{Positive limit of motion}
	MLimit	{Negative limit of motion}
	Moving	{Axis is moving}
	OLop	{Axis is open loop}
	VelZero	{Axis velicity is zero}
	StopLim	{Axis is stopped on limit}
	AmpEnbl	{Amplifier Enable}
	AmpFault {Amplifier Fault}
	FolErr	{Following Error}
	InPos	{Axis is in posiiton}
}

set GreenRed4 { { green lightgreen } { red pink } }
set RedGreen4 { { red pink } { green lightgreen } }

# Use to make relevant entry fields readonly in layout
#
set RO "-state readonly -readonlybackground white"

proc go { server cs axis args } {
    chkbino
    set axisValue [[set ::L$axis] get] 
    #DEBUG puts "go: axis = $axis, combobox arg = [set ::L$axis], axisValue = $axisValue"

    if { [string trim $axisValue] ne {} } {
	msg_cmd $server "$axis $axisValue" 240000

	# This "go" proc is called when moving the changer arm or elevator/tilt
	# with the "Go" button.

	# FB 1029: set current selected slot for bbx "go" operations, like it is done
	# in method select of changer.tcl, so cartoon-bino will attach and detach
	# the slot box from the changer arm appropriately in the display.
	# This value is what shows up in the "Current" button in the changer displays.,
	# it is maintained in the PMAC variables "mask", "filter", "grating1" and "grating2".

        switch $cs {
            mask -
            filter {
        	set curSelectedSlot [msg_get PMACBINO ${cs}ElevSlot]
            }
            grating1 -
            grating2 {
                set curSelectedSlot [msg_get PMACBINO ${cs}TiltSlot]
            }
        }

	set setCurrent 0

	# Criteria for setting the current selected slot:
	#   Moving arm to select position in a slot, OR
	#   Moving to a slot with the arm already in the select position
	#
	if { $axis eq "${cs}Elev" || $axis eq "${cs}Tilt" } {
	    set armPos [msg_get $server ${cs}ArmName] 
	    if { $armPos eq "select" } {
		set setCurrent 1
            }
        } elseif { $axis eq "${cs}Arm" && $axisValue == "select" } {
	    set setCurrent 1
	} 
	if { $setCurrent } {
  	    msg_cmd $server "${cs}-changer current $curSelectedSlot"
  	    msg_cmd $server "${cs}-changer save-state"
	}
    }
}
proc inc { server axis dir args } {
    chkbino
    if { [string trim [set ::Inc$axis]] ne {} } {
	msg_cmd $server "$axis [expr $dir*[set ::Inc$axis]] Inc" 240000
    }
}
proc abs { server axis args } {
    chkbino
    if { [string trim [set ::Abs$axis]] ne {} } {
	msg_cmd $server "$axis [set ::Abs$axis] Abs" 240000
    }
}

proc brake { server cs list } {

# Called by the Held/Free toggling button for each axis.  

    chkbino

    # Check the state of the brake override, which must be set in order 
    # for this state to change, and let the user know.

    if { [set ::${cs}BrakeOverride] == 0 } {
	error "${cs}BrakeOverride not set"
    } 
    
    foreach var $list {
	if { [set ::$var] == [set ::${var}FreeState] } { set value [set ::${var}HeldState]
	} else                                         { set value [set ::${var}FreeState] }

	set ::$var $value
	msg_set $server $var $value
    }
}

proc update-names { axis args } {
    #puts "$axis [set ::${axis}Names]"
    [set ::L$axis] configure -values [set ::${axis}Names]
}


proc paste { args } {
    set reply {}
    foreach block $args {
	set r {}
	foreach line [split $reply \n] next [split $block \n] {
	    append r "$line $next\n"
	}
	set reply $r
    }

    return $reply
}

proc limit { var w { colors { { green lightgreen } { red pink } } } { text {} } args } {
    set value [set ::$var]
    if { $value eq {} } { return }

    set state [expr { !![set ::$var] }]

    if { ![info exists ::$w] } { puts "no widget $w"; return }

    foreach w [set ::$w] {
	if { [info command $w] eq {} } { continue }

	$w configure       -background [lindex [lindex $colors $state] 0]
	catch {
	     $w configure -activebackground [lindex [lindex $colors $state] 1]
	}
	if { $text ne {} } {
	    $w configure -text [lindex $text $state]
	}
    }
}

proc lrake { var w { colors { { green lightgreen } { red pink } } } { text {} } args } {
    set state [expr [set ::$var] != [set ::${var}HeldState]]

    foreach w [set ::$w] {
	$w configure -background [lindex [lindex $colors $state] 0]
	catch {
	    $w configure -activebackground [lindex [lindex $colors $state] 1]
	}
	if { $text ne {} } {
	    $w configure -text   [lindex $text  $state]
	}
    }
}

proc abrak { ass list } {
    chkbino
    set value [expr ![set ::${ass}BrakeOverride]]

    foreach var $list {
	set ::${ass}BrakeOverride $value
	msg_set PMACBINO $var     $value
    }
}
proc sbrak { ass list args } {
    set over 0

    foreach var $list {
	if { [set ::$var] } { set over 1; break }
    }

    set ::${ass}BrakeOverride $over
}
proc xbrak { ass args } {
    [set ::${ass}brk] configure -background [lindex [lindex $::GreenRed4 [set ::${ass}BrakeOverride]] 0]
    [set ::${ass}brk] configure -activebackground [lindex [lindex $::GreenRed4 [set ::${ass}BrakeOverride]] 1]
}

proc stop { server cs   } { 
    chkbino
    puts "bbx stop pressed: msg_cmd $server \"abort $cs\" 2000 "           ;# useful for log
    msg_cmd $server "abort $cs"    2000
}

proc home { server axis } { chkbino; msg_cmd $server "$axis home" 120000 }

proc axiscol { server cs axis tag } {
    subst {


	! ::_${axis}OLop $tag -command "tweak $server $cs $axis" -hint "Click for low-level details of axis"      - - -
	= ${axis}Name $::RO >>                       		              - - -
	= ${axis}Pos $::RO >>                        		              - - -
	= ${axis}Actual $::RO >>                     		              - - -
	@ ::${axis}pl " + " -hint "+ limit switch" @ ::${axis}hl " h " @ ::${axis}ul " u " @ ::${axis}ml " - " -hint "- limit switch"
	= ${axis}MotorTemp $::RO >>                                         - - -
	! ::${axis}brk  "Held" -command "brake $server $cs ${axis}Brake" -hint "Toggle Brake Held/Free state"  - - -
	! ::${axis}home "Home" -command "home  $server $axis" -hint "Home this axis"         - - -
	! "Stop" -command "stop $server $cs" -hint "Stop axis motion"                          - - -

	ttk::combobox ::L$axis      -width 8 -justify right - -  ! Go -command "go  $server $cs $axis" -hint "Move to selection or specify focal plane coordinate position"
	row { -sticky news = Abs$axis  -width 10 -justify right ! Abs -command "abs $server $axis" -width 3 -hint "Move to absolute coordinate position" } - - - 
	row { -sticky news = Inc$axis  -width 10 -justify right ! +   -command "inc $server $axis +1" -hint "Incremental move in + direction" -width 1 -padx 5 ! -   -command "inc $server $axis -1" -hint "Incremental move in - direction" -width 1 -padx 5 } - - - 
	= ${cs}Status $::RO  - - - 
	row { [: bit $::StatusBits name { + - M O V S E A F In } { @ ::_$axis$bit $name -hint "$::StatusBitHints($bit)" }] } - - - 
    }
}
proc axisbox { server assembly args } {

    set ::${assembly}BrakeOverride 0

    set brakes {}
    foreach { cs axes } $args {
	lappend brakes ${cs}BrakeOverride
	set ::${cs}BrakeOverride 0
    }
    set brakes [lsort -uniq $brakes]

    set reply [subst {
    	. -entry.width 3 -sticky news

	& @ Axis   		  -
	& @ Name 		  -
	& @ Position 		  -
	& @ Actual 		  -
	& @ Limits -hint "red if axis in switch, green if not"		  -
	& @ Temp		  -
	& ! ::${assembly}brk Brake -width 5 -command "abrak $assembly { $brakes }" -hint "Toggle Brake Override (Red means Override on)" -
	& x 			  x
	& @ {}			  -
	& @ {}			  -
	& @ {}			  -
	& @ {}			  -
	& @ {}			  -
	& @ Status: 		  -
	& x         		  x
    }]
    foreach { cs axes } $args {
	set reply [paste $reply [axiscol $server $cs {*}$axes]]
    }

    foreach { cs axes } $args {
	trace variable ::${cs}BrakeOverride w "sbrak { $brakes }"
    }
    trace variable ::${assembly}BrakeOverride w "xbrak $assembly"

    # DEBUG
    #puts " ----------------------"
    #puts $reply
    #puts " ----------------------"

    return $reply
}

proc cordsub { server group cs args } {
    msg_subscribe $server ${cs}BrakeOverride ${cs}BrakeOverride    {} {} {} $group
    msg_variable  $server ${cs}BrakeOverride ${cs}BrakeOverride rw
    msg_subscribe $server ${cs}Status        ${cs}Status           {} {} {} $group

    foreach axis $args {
	axissub $server $group $cs$axis
    }
}
proc axissub { server group axis } {
    foreach limit { pl hl ul ml } {
	set L [string toupper [string index $limit 0]]

	msg_subscribe $server ${axis}${L}LimBit ${axis}${L}LimBit \
		"limit ${axis}${L}LimBit ${axis}${limit} { $::GreenRed4 } {}" {} {} $group
    }
    foreach bit $::StatusBits {
	switch $bit {
	 AmpEnbl  -
	 VelZero  -
	 InPos    {
	    msg_subscribe $server ${axis}${bit} ${axis}${bit} \
		    "limit ${axis}${bit}  _${axis}${bit} { $::RedGreen4 } {}" {} {} $group
	 }
	 default {
	    msg_subscribe $server ${axis}${bit} ${axis}${bit} \
		    "limit ${axis}${bit}  _${axis}${bit} { $::GreenRed4 } {}" {} {} $group
	 }
	}
    }

    #set ::${axis}BrakeHeldState 0
    #set ::${axis}BrakeFreeState 1

    # FB 1000: disable Focus brake button, since Focus axes don't have brakes
    # (and so lrake below will never get called )

    if { [string first "focus" [string tolower $axis]] > -1 } {
        [set ::${axis}brk] configure -state disabled -relief flat -text ""
    }

    msg_subscribe $server ${axis}BrakeHeldState ${axis}BrakeHeldState {}	1 {} $group
    msg_subscribe $server ${axis}BrakeFreeState ${axis}BrakeFreeState {}	1 {} $group
    msg_subscribe $server ${axis}Brake     ${axis}Brake     "lrake ${axis}Brake ${axis}brk  { $::GreenRed4 } { Held Free }" {} {} $group
    msg_subscribe $server ${axis}Homed     ${axis}Homed     "limit ${axis}Homed ${axis}home { $::RedGreen4 } {}"		 {} {} $group
    msg_subscribe $server ${axis}Actual    ${axis}Actual     { vformat %.3f }	.1 {} $group
    msg_subscribe $server ${axis}Pos       ${axis}Pos        { vformat %.3f }   .1 {} $group
    msg_subscribe $server ${axis}Name      ${axis}Name       { vformat %.3f }    {} {} $group
    msg_subscribe $server ${axis}Names     ${axis}Names      [list update-names $axis] {} {} $group

    msg_subscribe $server ${axis}PLimPos    ${axis}PLimPos   { vformat %.3f }	1 {} $group
    msg_subscribe $server ${axis}MLimPos    ${axis}MLimPos   { vformat %.3f }	1 {} $group
}
