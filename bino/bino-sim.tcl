
namespace eval bino {}

set ::bino::s1clktottimer -8388608
set ::bino::s1clkexptimer -8388608
set ::bino::s2clktottimer -8388608
set ::bino::s2clkexptimer -8388608

set    ::bino::maskArmAxisLimits(Names)   { MLimBit -1 PLimBit 428 HLimBit 10 ULimBit 280 Load -7.3 Engage 427.00 }
set   ::bino::maskElevAxisLimits(Names)   { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set  ::bino::filterArmAxisLimits(Names)   { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 Load -7.3 Engage 427.00 }
set ::bino::filterElevAxisLimits(Names)   { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set  ::bino::grating1ArmAxisLimits(Names) { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 Load 0    Engage 502 }
set ::bino::grating1TiltAxisLimits(Names) { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set ::bino::s1largeBladeLimits(Names)     { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }
set ::bino::s1smallBladeLimits(Names)     { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set  ::bino::grating2ArmAxisLimits(Names) { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 Load 0    Engage 502 }
set ::bino::grating2TiltAxisLimits(Names) { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set ::bino::s2largeBladeLimits(Names)     { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }
set ::bino::s2smallBladeLimits(Names)     { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set ::bino::guide1XLimits(Names)          { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }
set ::bino::guide2XLimits(Names)          { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }
set ::bino::guideSXLimits(Names)          { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set ::bino::guide1FocusLimits(Names)      { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }
set ::bino::guide2FocusLimits(Names)      { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }
set ::bino::guideSFocusLimits(Names)      { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set ::bino::wfsXLimits(Names)             { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }
set ::bino::wfsYLimits(Names)             { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }
set ::bino::wfsFocusLimits(Names)         { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

proc ::bino::sim-setall { g name indx op } {
    set ::bino::grating${g}AllPinsAreLocked [expr			\
		  [set ::bino::grating${g}slot1PinsAreLocked] *  1	\
		+ [set ::bino::grating${g}slot2PinsAreLocked] *  4	\
		+ [set ::bino::grating${g}slot3PinsAreLocked] * 16	\
		+ [set ::bino::grating${g}slot4PinsAreLocked] * 64]
}

proc ::bino::sim-setpin { slot type name indx op } {
    set ${slot}PinsAre$type [expr [set ${slot}PinA$type] + [set ${slot}PinB$type] * 2]
}

proc ::bino::sim-setlock { slot pins name indx op } {
	upvar #0 ${slot}PinsLock	  lock
	upvar #0 ${slot}PinsUnLock	unlock

    if { $unlock ne {} && $unlock } {
	foreach pin $pins {
	    after 100 "set ${slot}Pin${pin}Locked   0"
	    after 500 "set ${slot}Pin${pin}UnLocked 1"
	}

    } else {
	foreach pin $pins {
	    after 100 "set ${slot}Pin${pin}UnLocked 0"
	    after 500 "set ${slot}Pin${pin}Locked   1"
	}
    }
}

proc setexpr { var expr args } {
    set ::bino::$var [expr $expr]
}

proc grating-track-frame { g args } {
    upvar ::bino::grating${g}ArmAxisName  aname 
    upvar ::bino::grating${g}TiltAxisName tname 

    switch $tname {
     slot1 { set ::bino::grating${g}slot1Frame [expr { $aname eq "select" }] }
     slot2 { set ::bino::grating${g}slot2Frame [expr { $aname eq "select" }] }
     slot3 { set ::bino::grating${g}slot3Frame [expr { $aname eq "select" }] }
     slot4 { set ::bino::grating${g}slot4Frame [expr { $aname eq "select" }] }
    }
}

proc ::bino::sim-post {} {
    foreach changer { grating1 grating2 } {
	set current [set ::bino::$changer]

	foreach slot { 1 2 3 4 } {
	    set ::bino::${changer}slot${slot}Frame [expr { $current ne "slot$slot" }]
	}

	set ::bino::${changer}TiltAxisActual [lookup bino ${changer}TiltAxis $current]
	trace variable ::bino::${changer}ArmAxisName w "grating-track-frame 1"
    }
}

proc ::bino::sim-setup {} {
    foreach g { 1 2 } {
	foreach s { 1 2 3 4 } {
	    foreach { l value } { Locked 1 UnLocked 0 } {

		set ::bino::grating${g}slot${s}PinA$l $value
		set ::bino::grating${g}slot${s}PinB$l $value

		trace variable ::bino::grating${g}slot${s}PinA$l w "::bino::sim-setpin ::bino::grating${g}slot${s} $l"
		trace variable ::bino::grating${g}slot${s}PinB$l w "::bino::sim-setpin ::bino::grating${g}slot${s} $l"
	    }

	    set ::bino::grating${g}slot${s}PinsAreLocked 0

	    trace variable ::bino::grating${g}slot${s}PinsUnLock    w "::bino::sim-setlock ::bino::grating${g}slot${s} { A B }"
	    trace variable ::bino::grating${g}slot${s}PinsAreLocked w "::bino::sim-setall $g"

	    set ::bino::grating${g}slot${s}PinsLock   1
	    set ::bino::grating${g}slot${s}PinsUnLock 0
	    set ::bino::grating${g}slot${s}Frame      0
	}
    }

    trace variable ::bino::maskPinsUnLock w "::bino::sim-setlock ::bino::mask { A B }"
    foreach { l value } { Locked 1 UnLocked 0 } {
	set ::bino::maskPinA$l $value
	set ::bino::maskPinB$l $value
	trace variable ::bino::maskPinA$l w "::bino::sim-setpin ::bino::mask $l"
	trace variable ::bino::maskPinB$l w "::bino::sim-setpin ::bino::mask $l"
    }

    set ::bino::maskPinsLock     1
    set ::bino::maskPinsUnlock   0


    trace variable ::bino::filterPinsUnLock w "::bino::sim-setlock ::bino::filter sAre"

    set ::bino::filterPinsLock   1
    set ::bino::filterPinsUnlock 0

    trace variable ::bino::maskArmAxisActual     w "setexpr   maskFramePresent   {     \$::bino::maskArmAxisActual <= 0 }"
    trace variable ::bino::fitlerArmAxisActual   w "setexpr filterFramePresent   {   \$::bino::fitlerArmAxisActual <= 0 }"
    trace variable ::bino::grating1ArmAxisActual w "setexpr grating1FramePresent { \$::bino::grating1ArmAxisActual <= 0 }"
    trace variable ::bino::grating2ArmAxisActual w "setexpr grating2FramePresent { \$::bino::grating2ArmAxisActual <= 0 }"

}

<<<<<<< HEAD
proc ::bino::sim-setfid { setup axis name indx op } {
	upvar $name value

	set curr [set ::${setup}::${axis}Limits(Curr)]

	if { [string is double [set fid [lookup-pos $setup ${axis}Limits $value]]] } {
	    if { $curr ne {} } {
		set ::${setup}::${axis}$curr 0
		set ::${setup}::${axis}Limits(Curr) {}
	    }
	} else {
	    if { $curr ne $fid } {
		if { $curr ne {} } {
		    set ::${setup}::${axis}$curr 0
		}
		set ::${setup}::${axis}$fid 1
		set ::${setup}::${axis}Limits(Curr) $fid
	    }
	}
}

proc ::bino::sim-setup-axis { setup cs axis } {
    if { [info exists ::${setup}::${cs}${axis}Limits(Names)] } {
	trace variable ::${setup}::${cs}${axis}Actual w "::bino::sim-setfid ::${setup} ${cs}$axis"

	set list {}
	foreach { name pos } [set ::${setup}::${cs}${axis}Limits(Names)] {
	    lappend list [list $name $pos]

	    set ::${setup}::${cs}${axis}$name 0
	}
	set ::${setup}::${cs}${axis}Limits(Names) [lsort -index 1 -real $list]
	set ::${setup}::${cs}${axis}Limits(Curr) {}

	foreach bit $list {
	    set ::${setup}::${cs}${axis}$bit 0
	}
    }
}


proc update-clk { setup tag } {
	upvar ::${setup}::${tag}exposeMode	exposeMode
	upvar ::${setup}::${tag}shutterWait	shutterWait
	upvar ::${setup}::${tag}shutterSync	shutterSync
	upvar ::${setup}::${tag}exptimer	exptimer
	upvar ::${setup}::${tag}tottimer	tottimer
	upvar ::${setup}::${tag}exposing	exposing
	upvar ::${setup}::${tag}timeleft	timeleft
	upvar ::${setup}::${tag}elapsed		elapsed

    if { [catch {
	if { [set exptimer [expr $exptimer - ($update * [preprocess::CYCLES_PER_MSEC])]] < -8388608 } {
	    set exptimer -8388608
	}
	if { [set tottimer [expr $tottimer - ($update * [preprocess::CYCLES_PER_MSEC])]] < -8388608 } {
	    set tottimer -8388608
	}
	
	if { $exposing == 1 } {
	    set p2 [expr ($exptimer + 8388607) / [preprocess::CYCLES_PER_MSEC]]

	    if { $p2 < 0 } {
		set timeleft 0
	    } else {
		set timeleft $p2
	    }
	}

	if { $exposeMode >= 1 } {
	    set elapsed [expr { int((8388600 - $tottimer) / [preprocess::CYCLES_PER_MSEC]) }]
	}
    } reply] } { puts $reply }
}

proc ::bino::sim-update {} {
    update-clk bino s1clk 
    update-clk bino s2clk 

    after $update "::mega::sim-update $update"
}

proc ::bino::largeBladeAxisPreMove { tag setup cs axis inc rotary } {
	upvar ::${setup}::${tag}exposeMode	exposeMode
	upvar ::${setup}::${tag}shutterWait	shutterWait
	upvar ::${setup}::${tag}shutterSync	shutterSync
	upvar ::${setup}::${tag}exptimer	exptimer
	upvar ::${setup}::${tag}tottimer	tottimer
	upvar ::${setup}::${tag}exposing	exposing
	upvar ::${setup}::${tag}elapsed	elapsed

    if { $exposeMode > 1 } {
	if { $exposeMode == 3 } {
	    set tottimer   8388600
	    set exposeMode       2
	}

	set exptimer [expr [set ::${setup}::timeleft] * [preprocess::CYCLES_PER_MSEC] - 8388607]
	set exposing 1
    }

    if { $shutterWait } {
	set elapsed [expr int((8388600 - $tottimer + ($exptimer + 8388607)) / [preprocess::CYCLES_PER_MSEC])]
	set exposeMode 1
    }

    set shutterSync 0

    after idle [list ::pmac::sim-servo $setup $cs $axis $inc $rotary]
}
proc ::bino::smallBladeAxisPreMove { tag setup cs axis inc rotary } {
	upvar ::${setup}::${tag}exposeMode	exposeMode
	upvar ::${setup}::${tag}shutterWait	shutterWait
	upvar ::${setup}::${tag}shutterSync	shutterSync
	upvar ::${setup}::${tag}exptimer	exptimer
	upvar ::${setup}::${tag}tottimer	tottimer
	upvar ::${setup}::${tag}exposing	exposing
	upvar ::${setup}::${tag}elapsed		elapsed
	upvar ::${setup}::${tag}timestop	timestop

    while { $shutterSync } { vwait ::${setup}::shutterSync }

    if { $exposeMode > 0 } {
	if { $shutterWait } {
	    while { $exptimer !=  -8388608 } { vwait ::${setup}::exptimer }
	    set shutterWait 0

	    set timestop $tottimer
	    set elapsed  [expr int((8388600 - $tottimer) / [preprocess::CYCLES_PER_MSEC])]

	    set exposeMode 1
	}

	if { $exposeMode == 1 } {
	    set exposing   0
	    set exposeMode 0
	}
    }

    after idle [list ::pmac::sim-servo $setup $cs $axis $inc $rotary]
}

proc ::bino::s1largeBladeAxisPreMove { args } { largeBladeAxisPreMove s1clk {*}$args }
proc ::bino::s1smallBladeAxisPreMove { args } { smallBladeAxisPreMove s1clk {*}$args }
proc ::bino::s2largeBladeAxisPreMove { args } { largeBladeAxisPreMove s2clk {*}$args }
proc ::bino::s2smallBladeAxisPreMove { args } { smallBladeAxisPreMove s2clk {*}$args }

proc ::bino::sim-update {} {}

