
namespace eval nirmos {}

set    ::nirmos::maskArmAxisLimits(Names)   { MLimBit -1 PLimBit 428 HLimBit 10 ULimBit 280 Load -7.3 Engage 427.00 }
set   ::nirmos::maskElevAxisLimits(Names)   { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set ::nirmos::guide1XLimits(Names)          { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }
set ::nirmos::guide2XLimits(Names)          { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set ::nirmos::guide1YLimits(Names)          { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }
set ::nirmos::guide2YLimits(Names)          { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

set ::nirmos::guide1FocusLimits(Names)      { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }
set ::nirmos::guide2FocusLimits(Names)      { MLimBit -1 PLimBit 300 HLimBit 10 ULimBit 280 }

proc ::nirmos::sim-setpin { slot type name indx op } {
    set ${slot}PinsAre$type [expr [set ${slot}PinA$type] + [set ${slot}PinB$type] * 2]
}

proc ::nirmos::sim-setlock { slot pins name indx op } {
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
    set ::nirmos::$var [expr $expr]
}


proc ::nirmos::sim-post {} {
}

proc ::nirmos::sim-setup {} {

    trace variable ::nirmos::maskPinsUnLock w "::nirmos::sim-setlock ::nirmos::mask { A B }"
    foreach { l value } { Locked 1 UnLocked 0 } {
	set ::nirmos::maskPinA$l $value
	set ::nirmos::maskPinB$l $value
	trace variable ::nirmos::maskPinA$l w "::nirmos::sim-setpin ::nirmos::mask $l"
	trace variable ::nirmos::maskPinB$l w "::nirmos::sim-setpin ::nirmos::mask $l"
    }

    set ::nirmos::maskPinsLock     1
    set ::nirmos::maskPinsUnlock   0

    trace variable ::nirmos::maskArmAxisActual     w "setexpr   maskFramePresent   {     \$::nirmos::maskArmAxisActual <= 0 }"
}

proc ::nirmos::sim-setfid { setup axis name indx op } {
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

proc ::nirmos::sim-setup-axis { setup cs axis } {
    if { [info exists ::${setup}::${cs}${axis}Limits(Names)] } {
	trace variable ::${setup}::${cs}${axis}Actual w "::nirmos::sim-setfid ::${setup} ${cs}$axis"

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

proc ::nirmos::sim-update {} {}

