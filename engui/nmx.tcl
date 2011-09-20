#!/usr/bin/env tclkit8.6
#
package require Tk

source /data/mmti/src/mmtitcl/unix.tcl
source /data/mmti/src/mmtitcl/handy.tcl
source /data/mmti/src/mmtitcl/layout.tcl
source /data/mmti/src/mmtitcl/layout-optmenu.tcl
source /data/mmti/src/mmtitcl/template.tcl

source msgstat.tcl
source tweak.tcl
source axisbox.tcl
source debug.tcl

source /data/mmti/src/mmtitcl/srvinitinc.tcl

    set ::EStopErrorState 0
    set ::EStop           0

    proc estop { args } {
	if { $::EStop == $::EStopErrorState } {
	    $::wEStop configure -background red
	} else {
	    $::wEStop configure -background green
	}
    }

    proc match { args } {
	if { $::Match } {
	    $::match configure -background green
	} else {
	    $::match configure -background red
	}
    }

source /data/mmti/src/msg/msg.tcl


layout.register msg_stat -positional 3

set fslots "[: s [iota 0 9] { slot$s }] empty"
set mslots "[: s [iota 0 9] { slot$s }] empty"
set gslots "[: s [iota 1 4] { slot$s }] empty"
proc setpins { type where args } {
    switch $where {
	UnLock {
	    msg_set PMACNIRMOS ${type}PinsLock    0
	    msg_set PMACNIRMOS ${type}PinsUnLock  1
	}
	Lock {
	    msg_set PMACNIRMOS ${type}PinsLock    1
	    msg_set PMACNIRMOS ${type}PinsUnLock  0
	}
    }
}
proc pins { g where which args } {
    switch $where {
	UnLock {
	    msg_set PMACNIRMOS grating${g}slot${which}PinsLock    0
	    msg_set PMACNIRMOS grating${g}slot${which}PinsUnLock  1
	}
	Lock {
	    msg_set PMACNIRMOS grating${g}slot${which}PinsLock    1
	    msg_set PMACNIRMOS grating${g}slot${which}PinsUnLock  0
	}
    }
}

proc slot-g { g args } { msg_cmd PMACNIRMOS "grating$g-changer current [set ::grating$g]" }
proc slot-m { args }   { msg_cmd PMACNIRMOS "     mask-changer current [set ::mask]" }
proc slot-f { args }   { msg_cmd PMACNIRMOS "   filter-changer current [set ::filter]" }

proc grhome  { g args } { msg_cmd PMACNIRMOS "grating$g-changer home"             180000 }

proc slot  { changer slot } {
    switch $slot {
     empty   { msg_cmd PMACNIRMOS "$changer-changer select     $slot"  90000 }
     default { msg_cmd PMACNIRMOS "$changer-changer select slot$slot"  90000 }
    }
}


    msg_client PMACNIRMOS

layout.define frchanger { type prefix } {
    row {
	. -command.prefix "slot $type"

	  ! 0 ! empty - @ Current       optmenu -textvariable $type -listvariable ${prefix}slots -command "slot-$prefix"  - - - -
	& ! 1 ! 2 ! 3   @ { Pins A }    ! ::${prefix}ain  + -command "setpins $type Lock"
				        ! ::${prefix}aout - -command "setpins $type UnLock" 
	& ! 3 ! 4 ! 5   @ {       B } >> @ ::${prefix}bin  + @ ::${prefix}bout x
	& ! 7 ! 8 ! 9   x               x                                     x
    }
}
layout.define pokewheel { type } {
    row {
	. -command.prefix "slot $type"

	  ! 0 ! 1 
	& ! 2 ! 3
	& ! 4 ! 5 
	& ! 6 ! 7
    }
}

set env(POWSNIRMOS) .:8888
msg_client POWSNIRMOS

proc mcu { str } {
    set    sock  [socket 192.168.1.87 4003]
    puts  $sock "[lindex $argv 0]\r"
    flush $sock
    puts "$str -> [gets $sock]"
    close $sock
}

layout.define output { server io } {
    [set ::$io 0
     msg_subscribe $server $io $io "limit $io w$io { red green } { Off On }"
     proc $io {} "msg_set $server $io \$::$io]"
    ]
    @ $io -anchor e ! ::w$io Off -command $io 
}
layout.define  input { server io } {
    [set ::$io 0
     msg_subscribe $server $io $io "limit $io w$io { red green } { Off On }"
     proc $io {} "msg_set $server $io \$::$io]"
    ]
    @ ::w$io $io << -anchor w
}

layout -in . -subst {
	    . -sticky news
	    . -entry.width 5

      row {
	    . -sticky news
	    . -entry.width 8

	  msg_stat PMACNIRMOS NIRMOS "srvinit pmacnirmos restart"  = ServoClock >> = ServoClock2 >> @ ::match {Program Match} @ {    } @ ::wEStop EStop
	& @ {}
    }

    & notebook {
	page "  Wheels  " -sticky news {
	    . -sticky news
	    . -entry.width 5

	    & @ {}
	    & @ {} @ Filter - - - - - - - @ Grism - - -
	    [axisbox PMACNIRMOS wheels    top    { topWheel Top  }	\
				          bot    { botWheel Bottom }	\
					  grism  { grismWheel    Grism}]
	}
	page  "Wheel Brakes" {
	    [axisbox PMACNIRMOS wbrakes   top   { topBrake1   Brake1 }	\
				          top   { topBrake2   Brake2 }	\
				          bot   { botBrake1   Brake1 }	\
				          bot   { botBrake2   Brake2 }	\
					  grism { grismBrake1 Brake1 }	\
					  grism { grismBrake2 Brake2 }]
					  
	}
	page "   Mask   " {
	    & @ {}
	    & x x [frchanger mask   m] - - - - - - - 
	    & x x row { @ ::maskload Loaded @ ::maskenga Engage @ ::masksens Sense @ ::maskfram Frame } - - - - - - - 
	    & @ {}

	    [axisbox PMACNIRMOS mask      mask  { maskArm  Arm      }	\
				          mask  { maskElev Elev     }	\
					  mask  { maskGate   Gate   }	\
				          mask  { maskShield Shield }	\
				          mask  { maskPins   Pins   }]
	}
	page "   Tilt   " {
	    [axisbox PMACNIRMOS tilt      tilt  { tiltArc Arc }	\
				          tilt  { tiltBrake1  Brake1 }	\
				          tilt  { tiltBrake2  Brake2 }	\
				          tilt  { tiltTherm   Therm  }]
	}
	page "Pupil/Fiber" {
	    [axisbox PMACNIRMOS misc      pupil { pupilArm   Arm }	\
				          pupil { pupilMask  Mask }	\
				          fiber { fiberArm   Arm  }]
	}
    }

    & row { @ > = ::cmd command -width 40
	  & x   = reply }
}

bind $::cmd <KeyPress-Return> {
   set ::reply [msg_cmd PMACNIRMOS "pmac $::command" 10000]
   set ::command {}
}



    set  incolors { green  yellow }
    set outcolors { red    yellow }

    proc maskpins { axis prefix x io colors args } {
	upvar #0 ${axis}Pins$io pins

	if { $pins ne {} } {
	    [set ::${prefix}a$x]   configure -background [lindex $colors [expr !!($pins & 1)]]
	    [set ::${prefix}b$x]   configure -background [lindex $colors [expr !!($pins & 2)]]
	}
    }

    proc slotpins { g slot x io colors args } {
	upvar #0 grating${g}slot${slot}Pins$io pins

	if { $pins ne {} } {
	    [set ::g${g}a$slot$x] configure -background [lindex $colors [expr !!($pins & 1)]]
	    [set ::g${g}b$slot$x] configure -background [lindex $colors [expr !!($pins & 2)]]
	}
    }

    proc slotframe { g slot args } {
	upvar #0 grating${g}slot${slot}Frame frame

	if { $frame ne {} } { [set ::g${g}s${slot}s] configure -background [lindex { yellow green } [expr !!($frame & 1)]] }
    }
    proc move { line args } {
	foreach axis $args {
		set where [set ::$axis$line]
	    if { $where eq {} } {
		error "no place to move?"
	    }
	    lappend command $axis [set ::$axis$line]
	}
	msg_cmd PMACNIRMOS "move $command" 30000
    }

    proc brake { list } {
	foreach var $list {
	    set value [expr ![set ::$var]]
	    set ::$var $value
	    msg_set PMACNIRMOS $var $value
        }
    }

    proc vformat { format name indx op } {
	upvar 1 $name var
	catch { set var [format $format $var] }
    }

    msg_subscribe PMACNIRMOS ServoClock	  ServoClock	{}	.1
    msg_subscribe PMACNIRMOS ServoClock2	  ServoClock2	{}	.1

    msg_subscribe PMACNIRMOS mask		    mask
    msg_subscribe PMACNIRMOS maskPinsAreLocked      maskPinsAreLocked     "maskpins   mask   m out AreLocked     [list $outcolors]"
    msg_subscribe PMACNIRMOS maskPinsAreUnLocked    maskPinsAreUnLocked   "maskpins   mask   m  in AreUnLocked   [list $incolors]"
    msg_subscribe PMACNIRMOS maskArmAxisLoad        maskArmAxisLoad      	"limit maskArmAxisLoad   maskload { red green } {}"
    msg_subscribe PMACNIRMOS maskArmAxisEngage      maskArmAxisEngage    	"limit maskArmAxisEngage maskenga { red green } {}"
    msg_subscribe PMACNIRMOS maskFrameSense         maskFrameSense  	"limit maskFrameSense    masksens { red green } {}"
    msg_subscribe PMACNIRMOS maskFrameDeployed      maskFrameDeployed  	"limit maskFrameDeployed maskfram { red green } {}"


cordsub PMACNIRMOS mask		Arm Elev Gate Shield Pins
cordsub PMACNIRMOS tilt		Arc Brake1 Brake2 Therm
cordsub PMACNIRMOS pupil	Arm Mask
cordsub PMACNIRMOS fiber	Arm

cordsub PMACNIRMOS top		Wheel Brake1 Brake2
cordsub PMACNIRMOS bot		Wheel Brake1 Brake2
cordsub PMACNIRMOS grism	Wheel Brake1 Brake2


msg_subscribe PMACNIRMOS EStop		EStop		estop .1
msg_subscribe PMACNIRMOS Match		Match		match .1

#trace variable maskBrakeOverride     w { limit    maskBrakeOverride  frchangerbrk { green red } {} }

set maskBrakeOverride    0
set grating1BrakeOverride 0
set grating2BrakeOverride 0


proc print { value name indx op } {
	puts [format %x [set $value]]
}
