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

    proc encok { args } {
	if { !$::EncOK } {
	    $::wEncOK configure -background red
	} else {
	    $::wEncOK configure -background green
	}
    }

    proc safe2 { args } {
	if { !$::Safe2Move } {
	    $::wSafe configure -background green
	} else {
	    $::wSafe configure -background red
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
	    msg_set PMACBINO ${type}PinsLock    0
	    msg_set PMACBINO ${type}PinsUnLock  1
	}
	Lock {
	    msg_set PMACBINO ${type}PinsLock    1
	    msg_set PMACBINO ${type}PinsUnLock  0
	}
    }
}
proc pins { g where which args } {
    switch $where {
	UnLock {
	    msg_set PMACBINO grating${g}slot${which}PinsLock    0
	    msg_set PMACBINO grating${g}slot${which}PinsUnLock  1
	}
	Lock {
	    msg_set PMACBINO grating${g}slot${which}PinsLock    1
	    msg_set PMACBINO grating${g}slot${which}PinsUnLock  0
	}
    }
}

proc slot-g { g args } { msg_cmd PMACBINO "grating$g-changer current [set ::grating$g]" }
proc slot-m { args }   { msg_cmd PMACBINO "     mask-changer current [set ::mask]" }
proc slot-f { args }   { msg_cmd PMACBINO "   filter-changer current [set ::filter]" }

proc grhome  { g args } { msg_cmd PMACBINO "grating$g-changer home"             180000 }

proc slot  { changer slot } {
    switch $slot {
     empty   { msg_cmd PMACBINO "$changer-changer select     $slot"  90000 }
     default { msg_cmd PMACBINO "$changer-changer select slot$slot"  90000 }
    }
}

proc sidebox { g } {
    subst {
	    . -sticky news
	    . -entry.width 8

	    & ! ::g${g}home "Home  " -command "grhome $g" - 
	      @ Current >> - optmenu -textvariable grating$g -listvariable gslots -command "slot-g $g"  - - - -

	    & ! ::g${g}s1s "Slot 1" -command "slot grating$g 1" - x @ A ! ::g${g}a1p + -command "pins $g Lock 1"
	                                                                ! ::g${g}a1m - -command "pins $g UnLock 1" 
								  x @ B @ ::g${g}b1p + @ ::g${g}b1m " - "
	    & ! ::g${g}s2s "Slot 2" -command "slot grating$g 2" - x @ A ! ::g${g}a2p + -command "pins $g Lock 2" 
	                                                                ! ::g${g}a2m - -command "pins $g UnLock 2" 
								  x @ B @ ::g${g}b2p + @ ::g${g}b2m " - "
	    & ! ::g${g}s3s "Slot 3" -command "slot grating$g 3" - x @ A ! ::g${g}a3p + -command "pins $g Lock 3" 
	                                                                ! ::g${g}a3m - -command "pins $g UnLock 3" 
								  x @ B @ ::g${g}b3p + @ ::g${g}b3m " - "
	    & ! ::g${g}s4s "Slot 4" -command "slot grating$g 4" - x @ A ! ::g${g}a4p + -command "pins $g Lock 4" 
	                                                                ! ::g${g}a4m - -command "pins $g UnLock 4" 
								  x @ B @ ::g${g}b4p + @ ::g${g}b4m " - "
	    & ! Empty -command "slot grating$g empty" - row { 
			    . -label.width 8
			    @ ::g${g}load Loaded @ ::g${g}enga Engage @ ::g${g}fram Frame
			} - - - - - - - 

	    & @ {} @ Grating - - - - - - - @ Shutter - - - - - - -
	    [axisbox PMACBINO side$g	\
			grating${g} 	 [list grating${g}ArmAxis    Arm ]	\
			grating${g}	 [list grating${g}TiltAxis   Tilt]	\
			shutter${g}Small [list shutter${g}SmallBlade Small]	\
			shutter${g}Large [list shutter${g}LargeBlade Large] ]
    }
}

proc guiderbox { g } {
    subst {
	    . -sticky news
	    . -entry.width 5

	    [axisbox PMACBINO guide$g	\
			guide${g}X 	[list guide${g}X     X   ]	\
			guide${g}F	[list guide${g}Focus Focus  ]]
    }
}

    msg_client PMACBINO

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

set env(POWSBINO) .:8888
msg_client POWSBINO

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

	  msg_stat PMACBINO Binospec "srvinit pmacbino restart"  = ServoClock >> = ServoClock2 >> @ ::match {Program Match} @ {    } @ ::wEStop EStop @ ::wEncOK EncOK ! ::wSafe Safe2Move
	& @ {}
    }

    & notebook {
	page "Start Up" {
	}
	page "Mask/Filter" -sticky news {
	    . -sticky news
	    . -entry.width 5

	    & @ {}
	    & x x [frchanger mask   m] - - - - - - - 
                  [frchanger filter f] - - - - - - - 

	    & @ {}
	    & x x @ ::maskload Loaded @ ::maskenga Engage @ ::masksens Sense @ ::maskfram Frame x x
	      x x @ ::filtload Loaded @ ::filtenga Engage @ ::filtsens Sense @ ::filtfram Frame
	    & @ {}

	    & @ {} @ Mask - - - - - - - @ Filter - - - - - - - 
	    [axisbox PMACBINO frchanger mask   { maskArmAxis    Arm  }	\
				        mask   { maskElevAxis   Elev }	\
				        filter { filterArmAxis  Arm  }	\
				        filter { filterElevAxis Elev }]
	}
	page "Side 1" -sticky news { [sidebox 1] }
	page "Side 2" -sticky news { [sidebox 2] }
	page "WFS"     {
	    . -sticky news
	    . -entry.width 5

	    [axisbox PMACBINO wfs	\
			wfs 	[list wfsX     X   ]	\
			wfs 	[list wfsY     Y   ]	\
			wfsF	[list wfsFocus Focus  ]]
	}
	page "Guide" { 
	    . -sticky news
	    . -entry.width 5

	    [axisbox PMACBINO guide1			 \
			guide1X [list guide1X     X    ] \
			guide1F	[list guide1Focus Focus] \
			guide2X [list guide2X     X   ]	 \
			guide2F	[list guide2Focus Focus]
	    ]
	}
	#page "Guide 1" { [guiderbox 1] }
	#page "Guide 2" { [guiderbox 2] }
	page "SOG"     { [guiderbox S] }

	page "Adam" {
		-sticky news

		  @ {  } x x				@ {   }
		& x     row { ! ECY -command "mcu ECY"  @ {   } ! ECN -command "mcu ECN" }  - - 
		& @ {  } x x				@ {   }
	 	& x     [output POWSBINO pmacpower]	x [input POWSBINO pmacpower?]
		& x     [output POWSBINO ampcontrol]	x [input POWSBINO ampcontrol?]
		& x     [output POWSBINO ampmotor]	x [input POWSBINO ampmotor?]
		& x     [output POWSBINO ifpwbpower]	x [input POWSBINO ifpwbpower?]
		& x     [output POWSBINO ifpwbreset]	x [input POWSBINO ifpwbstat?]
		& x     [output POWSBINO ifpwbrs232]	x 
		& x     [output POWSBINO barpower]	x [input POWSBINO estop?]
	}
	page Debug { [debug PMACBINO] }
    }

    & row { @ > = ::cmd command -width 40
	  & x   = reply }
}

bind $::cmd <KeyPress-Return> {
   set ::reply [msg_cmd PMACBINO "pmac $::command" 10000]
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
	msg_cmd PMACBINO "move $command" 30000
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

    msg_subscribe PMACBINO ServoClock	  ServoClock	{}	.1
    msg_subscribe PMACBINO ServoClock2	  ServoClock2	{}	.1

    msg_subscribe PMACBINO mask		  	  mask
    msg_subscribe PMACBINO maskPinsAreLocked      maskPinsAreLocked     "maskpins   mask   m out AreLocked     [list $outcolors]"
    msg_subscribe PMACBINO maskPinsAreUnLocked    maskPinsAreUnLocked   "maskpins   mask   m  in AreUnLocked   [list $incolors]"
    msg_subscribe PMACBINO maskArmAxisLoad        maskArmAxisLoad      	"limit maskArmAxisLoad   maskload { red green } {}"
    msg_subscribe PMACBINO maskArmAxisEngage      maskArmAxisEngage    	"limit maskArmAxisEngage maskenga { red green } {}"
    msg_subscribe PMACBINO maskFrameSense         maskFrameSense  	"limit maskFrameSense    masksens { red green } {}"
    msg_subscribe PMACBINO maskFrameDeployed      maskFrameDeployed  	"limit maskFrameDeployed maskfram { red green } {}"

    msg_subscribe PMACBINO filter		  filter
    msg_subscribe PMACBINO filterPinsAreLocked    filterPinsAreLocked   "maskpins   filter f out AreLocked     [list $outcolors]"
    msg_subscribe PMACBINO filterPinsAreUnLocked  filterPinsAreUnLocked "maskpins   filter f  in AreUnLocked   [list $incolors]"
    msg_subscribe PMACBINO filterArmAxisLoad      filterArmAxisLoad    	"limit filterArmAxisLoad   filtload { red green } {}"
    msg_subscribe PMACBINO filterArmAxisEngage    filterArmAxisEngage  	"limit filterArmAxisEngage filtenga { red green } {}"
    msg_subscribe PMACBINO filterFrameSense       filterFrameSense  	"limit filterFrameSense    filtsens { red green } {}"
    msg_subscribe PMACBINO filterFrameDeployed    filterFrameDeployed   "limit filterFrameDeployed filtfram { red green } {}"

    foreach g { 1 2 } {
	msg_subscribe PMACBINO grating$g		grating$g

	msg_subscribe PMACBINO grating${g}slot1PinsAreLocked   grating${g}slot1PinsAreLocked "slotpins $g 1 m AreLocked [list $outcolors]"
	msg_subscribe PMACBINO grating${g}slot2PinsAreLocked   grating${g}slot2PinsAreLocked "slotpins $g 2 m AreLocked [list $outcolors]"
	msg_subscribe PMACBINO grating${g}slot3PinsAreLocked   grating${g}slot3PinsAreLocked "slotpins $g 3 m AreLocked [list $outcolors]"
	msg_subscribe PMACBINO grating${g}slot4PinsAreLocked   grating${g}slot4PinsAreLocked "slotpins $g 4 m AreLocked [list $outcolors]"

	msg_subscribe PMACBINO grating${g}slot1PinsAreUnLocked grating${g}slot1PinsAreUnLocked  "slotpins $g 1 p AreUnLocked   [list $incolors]"
	msg_subscribe PMACBINO grating${g}slot2PinsAreUnLocked grating${g}slot2PinsAreUnLocked  "slotpins $g 2 p AreUnLocked   [list $incolors]"
	msg_subscribe PMACBINO grating${g}slot3PinsAreUnLocked grating${g}slot3PinsAreUnLocked  "slotpins $g 3 p AreUnLocked   [list $incolors]"
	msg_subscribe PMACBINO grating${g}slot4PinsAreUnLocked grating${g}slot4PinsAreUnLocked  "slotpins $g 4 p AreUnLocked   [list $incolors]"

	msg_subscribe PMACBINO grating${g}slot1Frame        grating${g}slot1Frame    	"slotframe $g 1"
	msg_subscribe PMACBINO grating${g}slot2Frame        grating${g}slot2Frame   	"slotframe $g 2"
	msg_subscribe PMACBINO grating${g}slot3Frame        grating${g}slot3Frame   	"slotframe $g 3"
	msg_subscribe PMACBINO grating${g}slot4Frame        grating${g}slot4Frame   	"slotframe $g 4"

	msg_subscribe PMACBINO grating${g}ArmAxisLoad       grating${g}ArmAxisLoad      "limit grating${g}ArmAxisLoad   g${g}load { red green } {}"
	msg_subscribe PMACBINO grating${g}ArmAxisEngage     grating${g}ArmAxisEngage    "limit grating${g}ArmAxisEngage g${g}enga { red green } {}"
	msg_subscribe PMACBINO grating${g}FrameDeployed     grating${g}FrameDeployed  	"limit grating${g}FrameDeployed  g${g}fram { red green } {}"
    }


cordsub PMACBINO mask		ArmAxis ElevAxis
cordsub PMACBINO grating1Arm	Axis
cordsub PMACBINO grating1Tilt 	Axis
cordsub PMACBINO grating2Arm	Axis
cordsub PMACBINO grating2Tilt 	Axis
cordsub PMACBINO wfs		X Y
cordsub PMACBINO wfsF		ocus
cordsub PMACBINO guide1		X Focus
cordsub PMACBINO guide2		X Focus
cordsub PMACBINO guideS		X Focus
cordsub PMACBINO filter		ArmAxis ElevAxis
cordsub PMACBINO shutter1Small	Blade
cordsub PMACBINO shutter1Large	Blade
cordsub PMACBINO shutter2Small	Blade
cordsub PMACBINO shutter2Large	Blade

msg_subscribe PMACBINO EStop		EStop		estop .1
msg_subscribe PMACBINO EncoderOK	EncOK		encok .1
msg_subscribe PMACBINO Match		Match		match .1
msg_subscribe PMACBINO Safe2Move	Safe2Move	safe2 .1

proc safe2move { args } {
    msg_set PMACBINO Safe2Move [set ::Safe2Move [expr !$::Safe2Move]]
}

trace variable maskBrakeOverride     w { limit    maskBrakeOverride  frchangerbrk { green red } {} }
trace variable grating1BrakeOverride w { limit grating1BrakeOverride    side1brk  { green red } {} }
trace variable grating2BrakeOverride w { limit grating2BrakeOverride    side2brk  { green red } {} }

set maskBrakeOverride    0
set grating1BrakeOverride 0
set grating2BrakeOverride 0


proc print { value name indx op } {
	puts [format %x [set $value]]
}

