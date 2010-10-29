#!/usr/bin/env tclkit8.6
#
package require Tk

source msgstat.tcl
source /data/mmti/src/mmtitcl/srvinitinc.tcl

source /data/mmti/src/mmtitcl/unix.tcl
source /data/mmti/src/mmtitcl/handy.tcl
source /data/mmti/src/mmtitcl/layout.tcl
source /data/mmti/src/mmtitcl/layout-optmenu.tcl

source /data/mmti/src/msg/msg.tcl


layout.register msg_stat -positional 3

set slots { slot1 slot2 slot3 slot4 empty }
proc setpins { where args } {
    switch $where {
	In {
	    msg_set PMACBINO maskPinsOut 0
	    msg_set PMACBINO maskPinsIn  1
	}
	Out {
	    msg_set PMACBINO maskPinsOut 1
	    msg_set PMACBINO maskPinsIn  0
	}
    }
}
proc pins { where which args } {
    switch $where {
	In {
	    msg_set PMACBINO gratingslot${which}PinsOut 0
	    msg_set PMACBINO gratingslot${which}PinsIn  1
	}
	Out {
	    msg_set PMACBINO gratingslot${which}PinsOut 1
	    msg_set PMACBINO gratingslot${which}PinsIn  0
	}
    }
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

proc axiscol { cs axis tag } {
    subst {


	@ ::_${axis}OLop $tag                  - - -
	= ${axis}Name >>                       - - -
	= ${axis}Pos >>                        - - -
	= ${axis}Actual >>                     - - -
	@ ::${axis}pl "  +  " @ ::${axis}hl "  h  " @ ::${axis}ul "  u  " @ ::${axis}ml "  -  "
	@ ::${axis}Ps "  +  " x                     x                     @ ::${axis}Ms "  -  "
	= ${axis}MLimPos >> - = ${axis}PLimPos >> -
	! ::${axis}brk  "Held" -command "brake ${axis}Brake"   - - -
	! ::${axis}home "Home" -command "home $axis" - - -
					      
	= ${axis}1 >> - - -
	= ${axis}2 >> - - -

	= ${cs}Status  - - - 
    }
}
proc axisbox { assembly args } {
    set brakes {}
    foreach { cs axes } $args {
	lappend brakes ${cs}BrakeOverride
	foreach { axis tag } $axes { lappend movaxe $axis } 
    }

    set reply [subst {
    	. -entry.width 5 -sticky news

	& @ Axis   		  -
	& @ Name 		  -
	& @ Position 		  -
	& @ Actual 		  -
	& @ Limits		  -
	& x x
	& @ LimPos		  -
	& ! ::${assembly}brk Brake -width 5 -command "abrak ${assembly}BrakeOverride { $brakes }" -
	& x 			  x
	& @ {}			  -
	& x ! Go -command "move 1 $movaxe"
	& x ! Go -command "move 2 $movaxe"
	& @ {}
	& @ Status: -
    }]
    foreach { cs axes } $args {
	set reply [paste $reply [axiscol $cs {*}$axes]]
    }

    #puts " ----------------------"
    #puts $reply
    #puts " ----------------------"

    return $reply
}

set template:level 0

proc template { args } {
    incr ::template:level

    return [uplevel [subst {
        set _${::template:level} {}
        foreach {*}[lrange $args 0 end-1] { append _${::template:level} \[subst {[lindex $args end]}] }
        set _${::template:level}
    }]]

    incr {::template:level} -1
}

set StatusBits { PLimit MLimit Moving OLop VelZero StopLim AmpFault FolErr InPos }
set Axes       { maskArm maskElev gratingArm gratingTilt }

layout -in . {
	    . -sticky news
	    . -entry.width 5

      row {
	    . -sticky news
	    . -entry.width 8

	  msg_stat PMACBINO Binospec "srvinit pmacbino restart"  = ServoClock >> = ServoClock2 >> 
	& ! ::home "Home  " 
	& @ {}
    }

    & notebook {
	page "Mask" -sticky news {
	    . -sticky news
	    . -entry.width 5

	    & @ Pins ! ::min + -command "setpins In" ! ::mout - -command "setpins Out"
	    & @ {}
	    & ! ::mhome "Home  " - 
	    & @ {}
	    [axisbox mask mask { maskArmAxis Arm } mask { maskElevAxis Elev }]
	}
	page "Grating" -sticky news {
	    . -sticky news
	    . -entry.width 8

	    & ! ::ghome "Home  " - 
	      x @ Current optmenu -textvariable grating -listvariable slots - - - -command slot-s  - -

	    & ! ::s1s "Slot 1" - x @ A ! ::a1p + -command "pins In 1" ! ::a1m - -command "pins Out 1" x @ B @ ::b1p + @ ::b1m " - "
	    & ! ::s2s "Slot 2" - x @ A ! ::a2p + -command "pins In 2" ! ::a2m - -command "pins Out 2" x @ B @ ::b2p + @ ::b2m " - "
	    & ! ::s3s "Slot 3" - x @ A ! ::a3p + -command "pins In 3" ! ::a3m - -command "pins Out 3" x @ B @ ::b3p + @ ::b3m " - "
	    & ! ::s4s "Slot 4" - x @ A ! ::a4p + -command "pins In 4" ! ::a4m - -command "pins Out 4" x @ B @ ::b4p + @ ::b4m " - "
	    & ! Empty - row { 
			    . -label.width 8
			    @ ::load Loaded @ ::enga Engage @ ::fram Frame
			} - - - - - - - 

			
	    & @ {}
	    [axisbox grating gratingArm { gratingArmAxis Arm } gratingTilt { gratingTiltAxis Tilt }]
        }
	page Debug {
	      @ 0: = dbg0
	    & @ 1: = dbg1
	    & @ 2: = dbg2
	    & @ 3: = dbg3
	    & @ 4: = dbg4
	    & @ 5: = dbg5
	    & @ 6: = dbg6
	    & @ 7: = dbg7
	    & @ 8: = dbg8
	    & @ 9: = dbg9
	}
	page "Motot Status" {
		-sticky news
		-label.anchor w
	    & @ Bit [template axis { mask     grating  } { @ $axis - }]
	    & x     [template axis { Arm Elev Arm Tilt } { @ $axis   }]
	    [template bit $::StatusBits {
		& @ $bit << [template axis { maskArmAxis maskElevAxis gratingArmAxis gratingTiltAxis } { @ ::_$axis$bit {   } }]
	    }]
	}
    }

    & row { @ > = ::cmd command -width 40
	  & x   = reply }
}

bind $::cmd <KeyPress-Return> {
   set ::reply [msg_cmd PMACBINO "command $::command" 10000]
   set ::command {}
}


proc home   { args } { msg_cmd PMACBINO "grating-changer home"        180000 }
proc slot-1 { args } { msg_cmd PMACBINO "grating-changer select slot1" 90000 }
proc slot-2 { args } { msg_cmd PMACBINO "grating-changer select slot2" 90000 }
proc slot-3 { args } { msg_cmd PMACBINO "grating-changer select slot3" 90000 }
proc slot-4 { args } { msg_cmd PMACBINO "grating-changer select slot4" 90000 }
proc empty  { args } { msg_cmd PMACBINO "grating-changer select empty" 90000 }

proc slot-s { args } { msg_cmd PMACBINO "grating-changer current $::grating" }

    set  incolors { green  yellow }
    set outcolors { red    yellow }

    proc maskpins { x io colors args } {
	upvar #0 maskPins$io pins

	[set ::m$x] configure -background [lindex $colors [expr !!($pins & 1)]]
    }

    proc slotpins { slot x io colors args } {
	upvar #0 gratingslot${slot}Pins$io pins

	[set ::a$slot$x] configure -background [lindex $colors [expr !!($pins & 1)]]
	[set ::b$slot$x] configure -background [lindex $colors [expr !!($pins & 2)]]
    }

    proc slotframe { slot args } {
	upvar #0 gratingslot${slot}Frame frame

	[set ::s${slot}s] configure -background [lindex { yellow green } [expr !!($frame & 1)]]
    }
    proc limit { var w { colors { green red } } { text {} } args } {
	foreach w [set ::$w] {
	    $w configure -background [lindex $colors [set ::$var]]
	    if { $text ne {} } {
		$w configure -text [lindex $text [set ::$var]]
	    }
	}
    }


    proc move { line args } {
	foreach axis $args {
		set where [set ::$axis$line]
	    if { $where eq {} } {
		error "no place to move?"
	    }
	    lappend command $axis [set ::$axis$line]
	}
	msg_cmd PMACBINO "move $command" 30000
    }

    proc abrak { assembly list } {
	set value [expr ![set ::$assembly]]
	set ::$assembly $value
	foreach var $list {
	    set value [expr ![set ::$var]]
	    set ::$var $value
	    msg_set PMACBINO $var $value
        }
    }
    proc brake { list } {
	foreach var $list {
	    set value [expr ![set ::$var]]
	    set ::$var $value
	    msg_set PMACBINO $var $value
        }
    }

    proc vformat { format name indx op } {
	upvar 1 $name var
	catch { set var [format $format $var] }
    }

    msg_client PMACBINO

    msg_subscribe PMACBINO ServoClock	  ServoClock	{}	.1
    msg_subscribe PMACBINO ServoClock2	  ServoClock2	{}	.1

    msg_subscribe PMACBINO dbg0		  dbg0		{}	.1
    msg_subscribe PMACBINO dbg1		  dbg1		{}	.1
    msg_subscribe PMACBINO dbg2		  dbg2		{}	.1
    msg_subscribe PMACBINO dbg3		  dbg3		{}	.1
    msg_subscribe PMACBINO dbg4		  dbg4		{}	.1
    msg_subscribe PMACBINO dbg5		  dbg5		{}	.1
    msg_subscribe PMACBINO dbg6		  dbg6		{}	.1
    msg_subscribe PMACBINO dbg7		  dbg7		{}	.1
    msg_subscribe PMACBINO dbg8		  dbg8		{}	.1
    msg_subscribe PMACBINO dbg9		  dbg9		{}	.1

    msg_subscribe PMACBINO mask		  mask
    msg_subscribe PMACBINO maskPinsAreOut maskPinsAreOut "maskpins    in AreOut [list $outcolors]"
    msg_subscribe PMACBINO maskPinsAreIn  maskPinsAreIn  "maskpins   out AreIn   [list $incolors]"

    msg_subscribe PMACBINO grating		  grating

    msg_subscribe PMACBINO gratingslot1PinsAreOut  gratingslot1PinsAreOut "slotpins 1 m AreOut [list $outcolors]"
    msg_subscribe PMACBINO gratingslot2PinsAreOut  gratingslot2PinsAreOut "slotpins 2 m AreOut [list $outcolors]"
    msg_subscribe PMACBINO gratingslot3PinsAreOut  gratingslot3PinsAreOut "slotpins 3 m AreOut [list $outcolors]"
    msg_subscribe PMACBINO gratingslot4PinsAreOut  gratingslot4PinsAreOut "slotpins 4 m AreOut [list $outcolors]"

    msg_subscribe PMACBINO gratingslot1PinsAreIn   gratingslot1PinsAreIn  "slotpins 1 p AreIn   [list $incolors]"
    msg_subscribe PMACBINO gratingslot2PinsAreIn   gratingslot2PinsAreIn  "slotpins 2 p AreIn   [list $incolors]"
    msg_subscribe PMACBINO gratingslot3PinsAreIn   gratingslot3PinsAreIn  "slotpins 3 p AreIn   [list $incolors]"
    msg_subscribe PMACBINO gratingslot4PinsAreIn   gratingslot4PinsAreIn  "slotpins 4 p AreIn   [list $incolors]"

    msg_subscribe PMACBINO gratingslot1Frame       gratingslot1Frame	"slotframe 1"
    msg_subscribe PMACBINO gratingslot2Frame       gratingslot2Frame    "slotframe 2"
    msg_subscribe PMACBINO gratingslot3Frame       gratingslot3Frame    "slotframe 3"
    msg_subscribe PMACBINO gratingslot4Frame       gratingslot4Frame    "slotframe 4"

    msg_subscribe PMACBINO gratingArmLoad          gratingArmLoad       "limit gratingArmLoad       load { red green } {}"
    msg_subscribe PMACBINO gratingArmEngage        gratingArmEngage     "limit gratingArmEngage     enga { red green } {}"
    msg_subscribe PMACBINO gratingFramePresent     gratingFramePresent  "limit gratingFramePresent  fram { red green } {}"


proc home { axis } {
    puts "$axis home"

    msg_cmd PMACBINO "$axis home" 90000
}

proc cordsub { cs args } {
    proc $cs { args } [subst { msg_cmd PMACBINO "$cs \$args" 30000 }]

    msg_variable  PMACBINO ${cs}BrakeOverride ${cs}BrakeOverride rw
    msg_subscribe PMACBINO ${cs}Status        ${cs}Status 

    foreach axis $args {
	axissub $cs$axis
    }
}
proc axissub { axis } {
    foreach limit { pl hl ul ml } {
	set L [string toupper [string index $limit 0]]

	msg_subscribe PMACBINO ${axis}${L}LimBit ${axis}${L}LimBit \
		"limit ${axis}${L}LimBit ${axis}${limit} { green red } {}"
    }
    foreach bit $::StatusBits {
	msg_subscribe PMACBINO ${axis}${bit} ${axis}${bit} \
		"limit ${axis}${bit}  _${axis}${bit} { green red } {}"
    }
    msg_subscribe PMACBINO ${axis}Brake     ${axis}Brake     "limit ${axis}Brake ${axis}brk  { green red } {}"
    msg_subscribe PMACBINO ${axis}Homed     ${axis}Homed     "limit ${axis}Homed ${axis}home { red green } {}"
    msg_subscribe PMACBINO ${axis}Actual    ${axis}Actual     { vformat %.3f }	.1
    msg_subscribe PMACBINO ${axis}Pos       ${axis}Pos        { vformat %.3f }
    msg_subscribe PMACBINO ${axis}Name      ${axis}Name        { vformat %.3f }

    msg_subscribe PMACBINO ${axis}PLimPos    ${axis}PLimPos     { vformat %.3f }	1
    msg_subscribe PMACBINO ${axis}MLimPos    ${axis}MLimPos     { vformat %.3f }	1
}

cordsub mask		ArmAxis ElevAxis
cordsub gratingArm	Axis
cordsub gratingTilt 	Axis

trace variable maskBrakeOverride    w { limit    maskBrakeOverride    maskbrk      { green red } {} }
trace variable gratingBrakeOverride w { limit gratingBrakeOverride gratingbrk      { green red } {} }
set maskBrakeOverride    0
set gratingBrakeOverride 0


proc print { value name indx op } {
	puts [format %x [set $value]]
}

