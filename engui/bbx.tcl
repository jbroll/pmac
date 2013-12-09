#!/usr/bin/env tclkit8.6
#
package require Tk

option add *takeFocus 0

source /data/mmti/src/mmtitcl/unix.tcl
source /data/mmti/src/mmtitcl/hint.tcl
source /data/mmti/src/mmtitcl/handy.tcl
source /data/mmti/src/mmtitcl/layout.tcl
source /data/mmti/src/mmtitcl/layout-msg.tcl
source /data/mmti/src/mmtitcl/layout-optmenu.tcl
source /data/mmti/src/mmtitcl/template.tcl

source uuca-gui.tcl

source msgstat.tcl
source tweak.tcl
source axisbox.tcl
source debug.tcl

source estop.tcl
source actions.tcl

source logstail.tcl

source /data/mmti/src/mmtitcl/srvinitinc.tcl

#source srvui.tcl    ;# for Start/Stop notebook page

set Safe2MoveColors { red green }
set Safe2MoveActive { pink lightgreen }
set OnOffColors     { red green }


font create title -size 10 -weight bold

    proc encok { args } {
	if { !$::EncOK } {
	    $::wEncOK configure -background red
	} else {
	    $::wEncOK configure -background green
	}
    }

    proc power-up {} {
	exec srvinit powsbino restart 		; after  4000 "set ::wait 1" ; vwait ::wait

	msg_cmd POWSBINO "system24V   on"
	msg_cmd POWSBINO "mcea_power1 on"
	msg_cmd POWSBINO "mcea_power2 on"	; after  25000 "set ::wait 1" ; vwait ::wait


	msg_cmd POWSBINO "pwrpmac    on"	; after  3000 "set ::wait 1" ; vwait ::wait

	exec srvinit pmacbino restart 		; after  5000 "set ::wait 1" ; vwait ::wait

	msg_cmd POWSBINO "pwrcontrol on"	; after  1000 "set ::wait 1" ; vwait ::wait
	msg_cmd POWSBINO "pwrpwb     on" 	; after  1000 "set ::wait 1" ; vwait ::wait
	msg_cmd POWSBINO "pwbreset   on" 	; after  1000 "set ::wait 1" ; vwait ::wait

	msg_cmd POWSBINO "pwbreset   off" 	; after 10000 "set ::wait 1" ; vwait ::wait

	mcu ECY

	msg_cmd POWSBINO "pwrdrive   on"
    }

    proc power-down {} {
	msg_cmd POWSBINO "system24V   off"
	msg_cmd POWSBINO "mcea_power1 off"
	msg_cmd POWSBINO "mcea_power2 off"

	srvinit pmacbino stop
	srvinit powsbino stop
    }


source /data/mmti/src/msg/msg.tcl

set ::LIVE {}

proc reconnect {} {
    foreach item $::LIVE {
	msg_cmd PMACBINO "live add $item"
    }
}

msg_client PMACBINO reconnect
msg_client UUCABINO

msg_subscribe PMACBINO EStopErrorState	EStopErrorState	

layout.register msg_stat -positional 3

set fslots "[: s [iota 0 9] { slot$s }] empty"
set mslots "[: s [iota 0 9] { slot$s }] empty"
set gslots "[: s [iota 1 4] { slot$s }] empty"
proc setpins { type where args } {
    switch $where {
	UnLock {
	    #msg_set PMACBINO ${type}PinsLock    0
	    msg_set PMACBINO ${type}PinsUnLock  1
	}
	Lock {
	    #msg_set PMACBINO ${type}PinsLock    1
	    msg_set PMACBINO ${type}PinsUnLock  0
	}
    }
}
proc pins { g where which args } {
    switch $where {
	UnLock {
	    #msg_set PMACBINO grating${g}slot${which}PinsLock    0
	    msg_set PMACBINO grating${g}slot${which}PinsUnLock  1
	}
	Lock {
	    #msg_set PMACBINO grating${g}slot${which}PinsLock    1
	    msg_set PMACBINO grating${g}slot${which}PinsUnLock  0
	}
    }
}

proc slot-g { g args } { if { $::MsgSetting eq {} } { msg_cmd PMACBINO "grating$g-changer current [set ::grating$g]" } }
proc slot-m { args }   { if { $::MsgSetting eq {} } { msg_cmd PMACBINO "     mask-changer current [set ::mask]"      } }
proc slot-f { args }   { if { $::MsgSetting eq {} } { msg_cmd PMACBINO "   filter-changer current [set ::filter]"    } }

proc grhome  { g args } { msg_cmd PMACBINO "grating$g-changer home"             180000 }

proc slot  { changer slot } {
    switch $slot {
     empty   { msg_cmd PMACBINO "$changer-changer select     $slot"  90000 }
     default { msg_cmd PMACBINO "$changer-changer select slot$slot"  90000 }
    }
}

layout.define sidebox { g } {
    . -sticky news
    . -entry.width 8

    & @ { }
    & x x @ "Grating Changer $g" -font title -anchor w - - - x x x x @ "Shutter $g" -font title -anchor w - - - 
    & @ { }

    & ! ::g${g}home "Home  " -command "grhome $g" - 
      @ Current >> - optmenu -textvariable grating$g -listvariable gslots -command "slot-g $g" - -

    & ! ::g${g}s1s "Slot 1" -command "slot grating$g 1" - x @ A ! ::g${g}a1p + -command "pins $g Lock 1"
								! ::g${g}a1m - -command "pins $g UnLock 1" 
							  x @ B @ ::g${g}b1p + @ ::g${g}b1m -
    & ! ::g${g}s2s "Slot 2" -command "slot grating$g 2" - x @ A ! ::g${g}a2p + -command "pins $g Lock 2" 
								! ::g${g}a2m - -command "pins $g UnLock 2" 
							  x @ B @ ::g${g}b2p + @ ::g${g}b2m -
    & ! ::g${g}s3s "Slot 3" -command "slot grating$g 3" - x @ A ! ::g${g}a3p + -command "pins $g Lock 3" 
								! ::g${g}a3m - -command "pins $g UnLock 3" 
							  x @ B @ ::g${g}b3p + @ ::g${g}b3m -
    & ! ::g${g}s4s "Slot 4" -command "slot grating$g 4" - x @ A ! ::g${g}a4p + -command "pins $g Lock 4" 
								! ::g${g}a4m - -command "pins $g UnLock 4" 
							  x @ B @ ::g${g}b4p + @ ::g${g}b4m -
    & ! Empty -command "slot grating$g empty" - row { 
		    . -label.width 8
		    @ ::g${g}load Loaded @ ::g${g}enga Engage @ ::g${g}fram Frame
		} - - - - - - - - - - -

    [axisbox PMACBINO side$g	\
		grating${g} 	 [list grating${g}Arm    Arm ]	\
		grating${g}	 [list grating${g}Tilt   Tilt]	\
		shutter${g}Small [list shutter${g}SmallBlade Small]	\
		shutter${g}Large [list shutter${g}LargeBlade Large] ]
}

layout.define guiderbox { g } {
    . -sticky news
    . -entry.width 5

    [axisbox PMACBINO guide$g					\
		guide${g} 	[list guide${g}X     X   ]	\
		guide${g}F	[list guide${g}Focus Focus  ]]
}


layout.define frchanger { type prefix } {
    row {
	. -command.prefix "slot $type"

	  ! 0 ! empty - @ Current       optmenu -textvariable $type -listvariable ${prefix}slots -command "slot-$prefix"  - - - -
	& ! 1 ! 2 ! 3   @ { Pins A }    ! ::${prefix}ain  + -command "setpins $type Lock"
				        ! ::${prefix}aout - -command "setpins $type UnLock" 

	& [? { $type eq "mask" } { ! 4 ! 5 ! 6 } : { x x x }]   @ {       B } >> -pady 4 @ ::${prefix}bin  + @ ::${prefix}bout - 
	& [? { $type eq "mask" } { ! 7 ! 8 ! 9 }]
    }
}


proc mcu { str } {
    set    sock  [socket 192.168.1.87 4003]
    puts  $sock "$str\r"
    flush $sock
    after 100
    fconfigure $sock -blocking 0
    puts "$str -> [gets $sock]"
    close $sock
}

proc wfs-go    {} { msg_cmd PMACBINO "wfs $::wfsX $::wfsY" 20000 }
proc enter-led {} { msg_cmd PMACBINO "wfs-led enter" 20000 }
proc leave-led {} { msg_cmd PMACBINO "wfs-led leave" 20000 }


layout.define output { server name io } {
    [set ::$io 0
     proc $io {} "msg_cmd $server \"$io \[expr !\$::$io]\""
    ]
    @ "$name" -anchor e ! ::w$io Off -command $io 
}
layout.define  input { server io } {
    [set ::$io 0
     proc $io {} "msg_set $server $io \$::$io]"
    ]
    @ $io @ ::w$io $io << -anchor w
}

layout -in . -subst {
	    . -sticky news
	    . -entry.width 5

      row {
	    . -sticky news
	    . -entry.width 8

	  msg_stat PMACBINO Binospec "srvinit pmacbino restart"  = ServoClock >> = ServoClock2 >>
			@ ::match {Program Match} @ {    } [estop PMACBINO]
			@ ::wEncOK EncOK 
			! Safe2Move -background PMACBINO:Safe2Move@Safe2MoveColors,red
			      -activebackground PMACBINO:Safe2Move@Safe2MoveActive,pink
	& @ {}
    }

    & notebook {
	page "Start Up" {
	    . -sticky new

	  & @ {   } 
	  & x ! "Power Up"	x ! "Power Down" -sticky nes
	  & @ {   } 
	  & @ {   } 
	  & @ Details
	  & @ {   }  x x
	    row {
		-sticky news

		  @ {    } x x				@ {   }
		& x     row { ! ECY -command "mcu ECY"  @ {   } ! ECN -command "mcu ECN" }  - - 
		& @ {    } x x				@ {   }
	 	& x     [output POWSBINO "PMAC Power"     pwrpmac]	x [input POWSBINO pwrpmac?]
		& x     [output POWSBINO "Control Power"  pwrcontrol]	x [input POWSBINO pwrcontrol?]
		& x     [output POWSBINO "PWB Power"      pwrpwb]	x [input POWSBINO pwrpwb?]
		& x     [output POWSBINO "PWB Reset"      pwbreset]	x [input POWSBINO encpwb?]
		& x     [output POWSBINO "PWB rs323"      pwbrs232]	x 
		& x     [output POWSBINO "Drive Power"    pwrdrive]	x [input POWSBINO pwrdrive?]
		& x     [output POWSBINO "Bar Code Power" pwrbarcode]	x [input POWSBINO estop?]


		& @ {}
		& @ Temperatures -background yellow << -anchor w - - - - - -

			. -entry.width 5

		& x	@ CommPlate     = CommPlate	>>
		  x	@ SidePanel     = SidePanel	>>
		& x	@ BleedResistor = BleedResistor	>>
		  x	@ PowerPlate    = PowerPlate	>>
		& x	@ ColdPlate     = ColdPlate	>>
		  x	@ PlateAir      = PlateAir	>>
		& x	@ MezBoard      = MezBoard	>>
		  x	@ PMAC          = PMAC		>>
		& x	@ RackAir       = RackAir	>>
		  x	@ ACAir         = ACAir		>>
	    }
	  & x msg_stat POWSBINO PowerCtrl "srvinit powsbino restart" ! Log -command "logstail powsbino" ^
	  & x msg_stat PMACBINO Binospec  "srvinit pmacbino restart" ! Log -command "logstail pmacbino" ^
	  & @ { } -height 23 x                                       x                                  ^
	}
	page "Mask/Filter" -sticky news {
	    . -sticky news

	    & @ { }
	    & x x @ "Mask Changer" -font title -anchor w - - - x x x x @ "Filter Changer" -font title -anchor w - - - 
	    & @ { }
	    & x x [frchanger mask   m] - - - - - - - 
                  [frchanger filter f] - - - - - - - 

	    & @ {}
	    & x x row { @ ::maskload Loaded @ ::maskenga Engage @ ::masksens Sense @ ::maskfram Frame } - - - - - 
	      x x row { @ ::filtload Loaded @ ::filtenga Engage @ ::filtsens Sense @ ::filtfram Frame } - - - - - 
	    & @ {}
	    [axisbox PMACBINO frchanger mask   { maskArm    Arm  }	\
				        mask   { maskElev   Elev }	\
				        filter { filterArm  Arm  }	\
				        filter { filterElev Elev }]
	}
	page "Side 1" -sticky news { [sidebox 1] }
	page "Side 2" -sticky news { [sidebox 2] }
	page "WFS"     {
	    . -sticky news

	    & @ { }
	    & x x @ "Wave Front Sensor" -font title -anchor w - - - - - - -
	    & @ { }
	    & x x @ "Move WFS"  - @ X = wfsX >> -width 10 - - @ Y = wfsY >> -width 10 - - ! Go -command wfs-go - - -
	    & x x @ "LED Stalk" - x ! "Enter LED" - - x ! "Leave LED" - - 
	    & @ { }
	
	    [axisbox PMACBINO wfs	\
			wfs 	[list wfsX     X   ]	\
			wfs 	[list wfsY     Y   ]	\
			wfsF	[list wfsFocus Focus  ]]
	}
	page "Guide" { 
	    . -sticky news

	    & @ { }
	    & x x @ "Guider 1" -font title -anchor w - - - x x x x @ "Guider 2" -font title -anchor w - - - 
	    & @ { }
	    [axisbox PMACBINO guide1			 \
			guide1 	[list guide1X     X    ] \
			guide1F	[list guide1Focus Focus] \
			guide2 	[list guide2X     X   ]	 \
			guide1F	[list guide2Focus Focus]
	    ]
	}
	page "SOG"      {
	    . -sticky news

	    & @ { }
	    & x @ "Single Object Guider" -font title -anchor w x @ Lamps -font title -anchor w
	    & @ { }
	    & x x x row {
		& ! Shutter -background UUCABINO:shutter@OnOffColors,red ! HeNeAr -background UUCABINO:henear@OnOffColors,red 
		& ! Penray  -background  UUCABINO:penray@OnOffColors,red ! Incand -background UUCABINO:incand@OnOffColors,red
		}
		& @ { }

	   & @ { }
 	     row {
	    [axisbox PMACBINO guideS			\
			guideS 	[list guideSX     X   ]	\
			guideSF	[list guideSFocus Focus ]
	    ] }

	    @ {       }

	    row { [axisbox UUCABINO stage			\
			stage 	[list stageAxis    stage]
	    ]
	    }
	}

	page UUCA  { [uuca-gui] }
	page Debug { [debug PMACBINO] }
	#page {Start/Stop}     { [srvinit-ui] }
    }

    & row { @ > = ::cmd command -width 40
	  & x   = reply }
    & @ .hint Status -width 40 - - -
}

uuca-gui-init

hints .hint

bind $::cmd <KeyPress-Return> {
   set ::reply [msg_cmd PMACBINO "pmac $::command" 10000]
   set ::command {}
}
focus $::cmd



    set  incolors { { green lightgreen } { yellow lightyellow } }
    set outcolors { { red   pink       } { yellow lightyellow } }

    proc maskpins { axis prefix x io colors args } {
	upvar #0 ${axis}Pins$io pins

	if { $pins ne {} } {
	    [set ::${prefix}a$x]   configure -background       [lindex [lindex $colors [expr !!($pins & 1)]] 0]
	    [set ::${prefix}a$x]   configure -activebackground [lindex [lindex $colors [expr !!($pins & 1)]] 1]
	    [set ::${prefix}b$x]   configure -background       [lindex [lindex $colors [expr !!($pins & 2)]] 0]
	    [set ::${prefix}b$x]   configure -activebackground [lindex [lindex $colors [expr !!($pins & 2)]] 1]
	}
    }

    proc slotpins { g slot x io colors args } {
	upvar #0 grating${g}slot${slot}Pins$io pins

	if { $pins ne {} } {
	    [set ::g${g}a$slot$x] configure -background       [lindex [lindex $colors [expr !!($pins & 1)]] 0]
	    [set ::g${g}a$slot$x] configure -activebackground [lindex [lindex $colors [expr !!($pins & 1)]] 1]
	    [set ::g${g}b$slot$x] configure -background       [lindex [lindex $colors [expr !!($pins & 2)]] 0]
	    [set ::g${g}b$slot$x] configure -activebackground [lindex [lindex $colors [expr !!($pins & 2)]] 1]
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

    proc vformat { format name indx op } {
	upvar 1 $name var
	catch { set var [format $format $var] }
    }

    msg_subscribe PMACBINO ServoClock	  ServoClock	{}	.1
    msg_subscribe PMACBINO ServoClock2	  ServoClock2	{}	.1

    msg_subscribe PMACBINO mask		  	  mask
    msg_subscribe PMACBINO maskPinsAreLocked      maskPinsAreLocked     "maskpins   mask   m out AreLocked     [list $outcolors]"
    msg_subscribe PMACBINO maskPinsAreUnLocked    maskPinsAreUnLocked   "maskpins   mask   m  in AreUnLocked   [list $incolors]"
    msg_subscribe PMACBINO maskArmLoad            maskArmLoad      	"limit maskArmLoad   maskload { $RedGreen4 } {}"
    msg_subscribe PMACBINO maskArmEngage          maskArmEngage    	"limit maskArmEngage maskenga { $RedGreen4 } {}"
    msg_subscribe PMACBINO maskFrameSense         maskFrameSense  	"limit maskFrameSense    masksens { $RedGreen4 } {}"
    msg_subscribe PMACBINO maskFrameDeployed      maskFrameDeployed  	"limit maskFrameDeployed maskfram { $RedGreen4 } {}"

    msg_subscribe PMACBINO filter		  filter
    msg_subscribe PMACBINO filterPinsAreLocked    filterPinsAreLocked   "maskpins   filter f out AreLocked     [list $outcolors]"
    msg_subscribe PMACBINO filterPinsAreUnLocked  filterPinsAreUnLocked "maskpins   filter f  in AreUnLocked   [list $incolors]"
    msg_subscribe PMACBINO filterArmLoad          filterArmLoad    	"limit filterArmLoad   filtload { $RedGreen4 } {}"
    msg_subscribe PMACBINO filterArmEngage        filterArmEngage  	"limit filterArmEngage filtenga { $RedGreen4 } {}"
    msg_subscribe PMACBINO filterFrameSense       filterFrameSense  	"limit filterFrameSense    filtsens { $RedGreen4 } {}"
    msg_subscribe PMACBINO filterFrameDeployed    filterFrameDeployed   "limit filterFrameDeployed filtfram { $RedGreen4 } {}"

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

	msg_subscribe PMACBINO grating${g}ArmLoad       grating${g}ArmLoad      "limit grating${g}ArmLoad   g${g}load { $RedGreen4 } {}"
	msg_subscribe PMACBINO grating${g}ArmEngage     grating${g}ArmEngage    "limit grating${g}ArmEngage g${g}enga { $RedGreen4 } {}"
	msg_subscribe PMACBINO grating${g}FrameDeployed     grating${g}FrameDeployed  	"limit grating${g}FrameDeployed  g${g}fram { $RedGreen4 } {}"
    }



cordsub PMACBINO XX mask		Arm Elev
cordsub PMACBINO XX filter		Arm Elev
cordsub PMACBINO XX grating1		Arm Tilt
cordsub PMACBINO XX grating2		Arm Tilt
cordsub PMACBINO XX wfs			X Y
cordsub PMACBINO XX wfsF		ocus
cordsub PMACBINO XX guide1		X Focus
cordsub PMACBINO XX guide2		X Focus
cordsub PMACBINO XX guideS		X Focus
cordsub PMACBINO XX shutter1Small	Blade
cordsub PMACBINO XX shutter1Large	Blade
cordsub PMACBINO XX shutter2Small	Blade
cordsub PMACBINO XX shutter2Large	Blade
cordsub UUCABINO XX stage		Axis

catch { msg_waitgroup PMACBINO XX } reply

msg_subscribe PMACBINO EncoderOK	EncOK		encok .1
msg_subscribe PMACBINO Match		Match		match .1
msg_subscribe PMACBINO Safe2Move	Safe2Move 	   {} .1

msg_subscribe UUCABINO shutter shutter
msg_subscribe UUCABINO henear  henear
msg_subscribe UUCABINO penray  penray
msg_subscribe UUCABINO incand  incand

proc shutter { args } { msg_cmd UUCABINO "shutter [expr { !$::shutter }]" }
proc henear  { args } { msg_cmd UUCABINO "henear  [expr { !$::henear  }]" }
proc penray  { args } { msg_cmd UUCABINO "penray  [expr { !$::penray  }]" }
proc incand  { args } { msg_cmd UUCABINO "incand  [expr { !$::incand  }]" }

msg_subscribe POWSBINO pwrpmac     pwrpmac     "limit pwrpmac     wpwrpmac     { $RedGreen4 } { Off On }"
msg_subscribe POWSBINO pwrdrive    pwrdrive    "limit pwrdrive    wpwrdrive    { $RedGreen4 } { Off On }"
msg_subscribe POWSBINO pwrcontrol  pwrcontrol  "limit pwrcontrol  wpwrcontrol  { $RedGreen4 } { Off On }"
msg_subscribe POWSBINO pwrbarcode  pwrbarcode  "limit pwrbarcode  wpwrbarcode  { $RedGreen4 } { Off On }"
msg_subscribe POWSBINO pwrpwb      pwrpwb      "limit pwrpwb      wpwrpwb      { $RedGreen4 } { Off On }"
msg_subscribe POWSBINO pwbreset    pwbreset    "limit pwbreset    wpwbreset    { $RedGreen4 } { Off On }"
msg_subscribe POWSBINO pwbrs232    pwbrs232    "limit pwbrs232    wpwbrs232    { $RedGreen4 } { Off On }"

msg_subscribe POWSBINO pwrpmac?    pwrpmac?    "limit pwrpmac?    wpwrpmac?    { $RedGreen4 } { Off On }"
msg_subscribe POWSBINO pwrdrive?   pwrdrive?   "limit pwrdrive?   wpwrdrive?   { $GreenRed4 } { On Off }"
msg_subscribe POWSBINO pwrcontrol? pwrcontrol? "limit pwrcontrol? wpwrcontrol? { $GreenRed4 } { On Off }"
msg_subscribe POWSBINO pwrpwb?     pwrpwb?     "limit pwrpwb?     wpwrpwb?     { $GreenRed4 } { On Off }"
msg_subscribe POWSBINO encpwb?     encpwb?     "limit encpwb?     wencpwb?     { $GreenRed4 } { On Off }"
msg_subscribe POWSBINO estop?      estop?      "limit estop?      westop?      { $GreenRed4 } { On Off }"


msg_subscribe POWSBINO CommPlate     CommPlate    	"vformat %.1f"
msg_subscribe POWSBINO SidePanel     SidePanel    	"vformat %.1f"
msg_subscribe POWSBINO BleedResistor BleedResistor	"vformat %.1f"
msg_subscribe POWSBINO PowerPlate    PowerPlate   	"vformat %.1f"
msg_subscribe POWSBINO ColdPlate     ColdPlate    	"vformat %.1f"
msg_subscribe POWSBINO PlateAir      PlateAir     	"vformat %.1f"
msg_subscribe POWSBINO MezBoard      MezBoard     	"vformat %.1f"
msg_subscribe POWSBINO PMAC          PMAC         	"vformat %.1f"
msg_subscribe POWSBINO RackAir       RackAir      	"vformat %.1f"
msg_subscribe POWSBINO ACAir         ACAir        	"vformat %.1f"

# SLIGHT BOZO: uuca-gui-init also does a msg_client UUCABINO, and this causes the message
# Global variable UUCABINO exists : cannot open client connection
# to appear in bbxbino.log.



proc safe2move { args } {
    msg_set PMACBINO Safe2Move [set ::Safe2Move [expr !$::Safe2Move]]
}

catch { 
    set maskBrakeOverride    0
    set grating1BrakeOverride 0
    set grating2BrakeOverride 0
}

trace variable maskBrakeOverride     w "limit    maskBrakeOverride  frchangerbrk { $GreenRed4 } {}"
trace variable grating1BrakeOverride w "limit grating1BrakeOverride    side1brk  { $GreenRed4 } {}"
trace variable grating2BrakeOverride w "limit grating2BrakeOverride    side2brk  { $GreenRed4 } {}"


proc print { value name indx op } {
	puts [format %x [set $value]]
}
