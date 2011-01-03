
namespace eval mmirs {}

proc ::mmirs::sim-detents { cs axis name indx op } {
    upvar $name value
    switch $op {
     w {
	set bit [expr ![string is double $value]]

	set ::mmirs::${cs}${axis}HLimBit $bit
	set ::mmirs::${cs}${axis}MLimBit $bit
     }
    }
}

proc mmirs::sim-lvdt { cs axis name indx op } {
	set ::mmirs::LVDTmm [set ::mmirs::${cs}${axis}Actual]
}

proc ::mmirs::sim-update {} {}
proc ::mmirs::sim-setup-axis { setup cs axis } {
    switch $axis {
     Wheel {
	trace variable ::mmirs::${cs}${axis}Name w "::mmirs::sim-detents $cs $axis"
     }
     Cam {
	trace variable ::mmirs::${cs}${axis}Actual w "::mmirs::sim-lvdt $cs $axis"
     }
    }
}

proc ::mmirs::sim-setup {} {
    set ::mmirs::wfsg1LEDEnbl 0
    set ::mmirs::wfsg2LEDEnbl 0
}

proc ::mmirs::sim-post {} {
    set ::pmac::programs(&[preprocess::wfsg1FocusCNumber][preprocess::wfsg1FocusAxisLetter]=0.0) "set ::mmirs::wfsg1FocusActual 0"
    set ::pmac::programs(&[preprocess::wfsg2FocusCNumber][preprocess::wfsg2FocusAxisLetter]=0.0) "set ::mmirs::wfsg2FocusActual 0"
}
