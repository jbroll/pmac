
namespace eval bino {}

set    ::bino::maskArmAxisLimits(Names)   { MLimBit -1 PLimBit 428 HLimBit 10 ULimBit 280 Load -7.3 Engage 427.00 }
set   ::bino::maskElevAxisLimits(Names)   { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set  ::bino::filterArmAxisLimits(Names)   { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 Load -7.3 Engage 427.00 }
set ::bino::filterElevAxisLimits(Names)   { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set  ::bino::grating1ArmAxisLimits(Names) { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 Load 0    Engage 502 }
set ::bino::grating1TiltAxisLimits(Names) { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set ::bino::shutter1UpperLimits(Names)    { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }
set ::bino::shutter1LowerLimits(Names)    { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set  ::bino::grating2ArmAxisLimits(Names) { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 Load 0    Engage 502 }
set ::bino::grating2TiltAxisLimits(Names) { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set ::bino::shutter2UpperLimits(Names)    { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }
set ::bino::shutter2LowerLimits(Names)    { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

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

proc ::bino::sim-update {} {}

