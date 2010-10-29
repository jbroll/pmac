#!/usr/bin/env tclkit8.6
#
package require Tk

source ../mmirs/msgstat.tcl
source ../mmirs/tweak.tcl
source ../mmirs/axisbox.tcl

source /data/mmti/src/mmtitcl/srvinitinc.tcl

source /data/mmti/src/mmtitcl/unix.tcl
source /data/mmti/src/mmtitcl/handy.tcl
source /data/mmti/src/mmtitcl/layout.tcl
source /data/mmti/src/mmtitcl/layout-optmenu.tcl
source /data/mmti/src/mmtitcl/template.tcl


source /data/mmti/src/msg/msg.tcl


layout.register msg_stat -positional 3

set slots { slot1 slot2 slot3 slot4 empty }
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

proc slot-s { g args } { msg_cmd PMACBINO "grating$g-changer current [set ::grating$g]" }

proc home  { g args } { msg_cmd PMACBINO "grating$g-changer home"             180000 }

proc slot  { changer slot } {
    switch $slot {
     empty   { msg_cmd PMACBINO "$changer-changer select     $slot"  90000 }
     default { msg_cmd PMACBINO "$changer-changer select slot$slot"  90000 }
    }
}

set StatusBits { PLimit MLimit Moving OLop VelZero StopLim AmpFault FolErr InPos }

proc sidebox { g } {
    subst {
	    . -sticky news
	    . -entry.width 8

	    & ! ::g${g}home "Home  " -command "home $g" - 
	      @ Current >> - optmenu -textvariable grating$g -listvariable slots -command "slot-s $g"  - - - -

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
	    [axisbox PMACBINO grating$g	\
			grating${g}Arm 	[list grating${g}ArmAxis  Arm   ]	\
			grating${g}Tilt	[list grating${g}TiltAxis Tilt  ]	\
			shutter${g} 	[list shutter${g}Upper    Upper ]	\
			shutter${g} 	[list shutter${g}Lower    Lower ] ]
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
	page "Mask/Filter" -sticky news {
	    . -sticky news
	    . -entry.width 5

	    & @ {}

	. -command.prefix "slot mask"    & x x ! 0 ! empty - x      x                                        x
        . -command.prefix "slot filter"    x x ! 0 ! empty -

	. -command.prefix "slot mask"    & x x ! 1 ! 2 ! 3   @ Pins ! ::min + -command "setpins mask   Lock" ! ::mout - -command "setpins mask   UnLock" 
	. -command.prefix "slot filter"    x x ! 1 ! 2 ! 3   @ Pins ! ::fin + -command "setpins filter Lock" ! ::fout - -command "setpins filter UnLock" 

	. -command.prefix "slot mask"    & x x ! 3 ! 4 ! 5   x      x                                        x
	. -command.prefix "slot filter"    x x ! 3 ! 4 ! 5 

	. -command.prefix "slot mask"    & x x ! 7 ! 8 ! 9   x      x                                        x
	. -command.prefix "slot filter"    x x ! 7 ! 8 ! 9 

	    & @ {}
	    & x x @ ::maskload Loaded @ ::maskenga Engage @ ::maskfram Frame x x x
	      x x @ ::filtload Loaded @ ::filtenga Engage @ ::filtfram Frame
	    & @ {}

	    & @ {} @ Mask - - - - - - - @ Filter - - - - - - - 
	    [axisbox PMACBINO mask mask   { maskArmAxis    Arm  }	\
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
	page "Motor Status" {
		-sticky news
		-label.anchor w
	    & @ Bit [: axis { mask     filter grating1 shutter1 grating2 shutter2 guide1 guide2 SOG  WFS } { @ $axis - }] -
	    & x     [: axis { Arm Elev Arm Elev Arm Tilt Upper Lower Arm Tilt Upper Lower X Focus X Focus X Focus X Y Focus } { @ $axis   }]
	    [: bit $::StatusBits {
		& @ $bit << [: axis {	maskArmAxis     maskElevAxis     filterArmAxis filterElevAxis
					grating1ArmAxis grating1TiltAxis shutter1Upper shutter1Lower 
					grating2ArmAxis grating2TiltAxis shutter2Upper shutter2Lower 
					guide1X	  	guide1Focus
					guide2X	  	guide2Focus
					guideSX	  	guideSFocus
					wfsX	  	wfsY wfsFocus
				} { @ ::_$axis$bit {   } }]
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



    set  incolors { green  yellow }
    set outcolors { red    yellow }

    proc maskpins { axis prefix x io colors args } {
	upvar #0 ${axis}Pins$io pins

	if { $pins ne {} } {
	    [set ::${prefix}$x]   configure -background [lindex $colors [expr !!($pins & 1)]]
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
    proc limit { var w { colors { green red } } { text {} } args } {
	foreach w [set ::$w] {
	    $w configure -background [lindex $colors [set ::$var]]
	    if { $text ne {} } {
		$w configure -text [lindex $text [set ::$var]]
	    }
	}
    }
    proc limit { var w { colors { green red } } { text {} } args } {
        foreach w [set ::$w] {
            set value [set ::$var]

            if { $value ne {} } {
                $w configure -background [lindex $colors $value]
                if { $text ne {} } {
                    $w configure -text [lindex $text $value]
                }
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

    msg_subscribe PMACBINO mask		  	  mask
    msg_subscribe PMACBINO maskPinsAreLocked      maskPinsAreLocked     "maskpins   mask   m out AreLocked     [list $outcolors]"
    msg_subscribe PMACBINO maskPinsAreUnLocked    maskPinsAreUnLocked   "maskpins   mask   m  in AreUnLocked   [list $incolors]"
    msg_subscribe PMACBINO maskArmAxisLoad        maskArmAxisLoad      	"limit maskArmAxisLoad   maskload { red green } {}"
    msg_subscribe PMACBINO maskArmAxisEngage      maskArmAxisEngage    	"limit maskArmAxisEngage maskenga { red green } {}"
    msg_subscribe PMACBINO maskFramePresent       maskFramePresent  	"limit maskFramePresent  maskfram { red green } {}"

    msg_subscribe PMACBINO filter		  filter
    msg_subscribe PMACBINO filterPinsAreLocked    filterPinsAreLocked   "maskpins   filter f out AreLocked     [list $outcolors]"
    msg_subscribe PMACBINO filterPinsAreUnLocked  filterPinsAreUnLocked "maskpins   filter f  in AreUnLocked   [list $incolors]"
    msg_subscribe PMACBINO filterArmAxisLoad      filterArmAxisLoad    	"limit filterArmAxisLoad   maskload { red green } {}"
    msg_subscribe PMACBINO filterArmAxisEngage    filterArmAxisEngage  	"limit filterArmAxisEngage maskenga { red green } {}"
    msg_subscribe PMACBINO filterFramePresent     filterFramePresent  	"limit filterFramePresent  maskfram { red green } {}"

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
	msg_subscribe PMACBINO grating${g}FramePresent      grating${g}FramePresent  	"limit grating${g}FramePresent  g${g}fram { red green } {}"
    }


proc home { axis } {
    puts "$axis home"

    msg_cmd PMACBINO "$axis home" 90000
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
cordsub PMACBINO shutter1	Upper Lower
cordsub PMACBINO shutter2	Upper Lower

trace variable maskBrakeOverride     w { limit    maskBrakeOverride    maskbrk      { green red } {} }
trace variable grating1BrakeOverride w { limit gratingBrakeOverride grating1brk      { green red } {} }
set maskBrakeOverride    0
set gratingBrakeOverride 0


proc print { value name indx op } {
	puts [format %x [set $value]]
}

