
namespace eval mega {}

set ::mega::exposing   0
set ::mega::total      0
set ::mega::timeleft   0
set ::mega::elapsed    0
set ::mega::exptimer  -8388607
set ::mega::clockcall {}

proc ::mega::sim-update { update } {
    if { [catch {
	if { $::mega::exposing } {
	    if { $::mega::exptimer > -8388607 } {
		set ::mega::exptimer [expr  $::mega::exptimer - ($update * [preprocess::CYCLES_PER_MSEC])]
		if { $::mega::exptimer <= -8388607 } {
		    set ::mega::exptimer -8388607
		}
	    } else {
		if { $::mega::clockcall ne {} } {
		    {*}$::mega::clockcall
		    set ::mega::clockcall {}
		}
	    }

	    set ::mega::timeleft [expr int(($::mega::exptimer + 8388607) / [preprocess::CYCLES_PER_MSEC])]
	    set ::mega::elapsed  [expr $::mega::exptotal - $::mega::timeleft]
	}
    } reply] } { puts $reply }

    after $update "::mega::sim-update $update"
}

proc ::mega::sim-kmove { bits } {
    after 10000 "set ::mega::WFSStatusBits $bits"
}

proc ::mega::sim-largeBladeTimerStart {} {
    set ::mega::shutterSync 0
    set ::mega::exposing    1
    set ::mega::exptimer [expr $::mega::timeleft * [preprocess::CYCLES_PER_MSEC] - 8388607]

    ::pmac::sim-move mega large Abs Blade
}

proc ::mega::sim-largeBladeTimerStop {} {
    set ::mega::shutterSync 0
    set ::mega::exposing    0

    ::pmac::sim-move mega large Abs Blade
}

proc ::mega::sim-smallBladeTimerWait {} {
    set ::mega::clockcall "::pmac::sim-move mega small Abs Blade"
}

proc ::mega::sim-post {} {
    set cs [::preprocess::largeCSNumber]

    set ::pmac::programs(&${cs}B[::preprocess::MoveAxisTimerstartlargeBlade]R)	::mega::sim-largeBladeTimerStart
    set ::pmac::programs(&${cs}B[::preprocess::MoveAxisTimerstoplargeBlade]R)	::mega::sim-largeBladeTimerStop

    set cs [::preprocess::smallCSNumber]

    set ::pmac::programs(&${cs}B[::preprocess::MoveAxisTimerwaitsmallBlade]R)	::mega::sim-smallBladeTimerWait

    set ::pmac::programs([::preprocess::WFSSelectBits]=2)	"::mega::sim-kmove 2"
    set ::pmac::programs([::preprocess::WFSSelectBits]=4)	"::mega::sim-kmove 4"
    set ::pmac::programs([::preprocess::WFSSelectBits]=8)	"::mega::sim-kmove 8"

    set ::mega::WFSStatusBits 	0
    set ::mega::WFSCamPwr	1
    set ::mega::WFSPleoraPwr	1

    ::mega::sim-update 250
}

