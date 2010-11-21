
namespace eval mega {}

set ::mega::exptime   0
set ::mega::exptimer  -8388607
set ::mega::clock     0
set ::mega::clockcall {}

proc ::mega::sim-update { update } {
    if { [catch {
	if { $::mega::clock } {
	    if { $::mega::exptimer > -8388607 } {
		set ::mega::exptimer [expr  $::mega::exptimer - ($update * [preprocess::CYCLES_PER_MSEC])]
		if { $::mega::exptimer < -8388607 } {
		    set ::mega::exptimer -8388607
		}
		set ::mega::exptime  [expr int(($::mega::exptimer + 8388607) / 1000.0 / [preprocess::CYCLES_PER_MSEC])]
	    } else {
		set ::mega::clock   0
		set ::mega::exptime 0

		if { $::mega::clockcall ne {} } {
		    {*}$::mega::clockcall
		}
	    }
	}
    } reply] } { puts $reply }

    after $update "::mega::sim-update $update"
}

proc ::mega::sim-kmove { bits } {
    after 10000 "set ::mega::WFSStatusBits $bits"
}

proc ::mega::sim-clock-start {} { set ::mega::clock 1 }
proc ::mega::sim-clock-stop  {} { set ::mega::clock 0 }

proc ::mega::sim-smallBladeTimerStart {} {
    set ::mega::clock 1
    set ::mega::shutterSync 0

    ::pmac::sim-move mega small Abs Blade
}

proc ::mega::sim-smallBladeTimerStop {} {
    set ::mega::clock 0
    set ::mega::shutterSync 0

    ::pmac::sim-move mega small Abs Blade
}

proc ::mega::sim-largeBladeTimerWait {} {
    set ::mega::clockcall "::pmac::sim-move mega large Abs Blade"
}

proc ::mega::sim-post {} {
    set cs [::preprocess::smallCSNumber]

    set ::pmac::programs(&${cs}B[::preprocess::MoveAxisTimerstartsmallBlade]R)	::mega::sim-smallBladeTimerStart
    set ::pmac::programs(&${cs}B[::preprocess::MoveAxisTimerstopsmallBlade]R)	::mega::sim-smallBladeTimerStop

    set cs [::preprocess::largeCSNumber]

    set ::pmac::programs(&${cs}B[::preprocess::MoveAxisTimerwaitlargeBlade]R)	::mega::sim-largeBladeTimerWait

    set ::pmac::programs(i68=16)	::mega::sim-clock-start
    set ::pmac::programs(i68=15)	::mega::sim-clock-stop

    set ::pmac::programs([::preprocess::WFSSelectBits]=2)	"::mega::sim-kmove 2"
    set ::pmac::programs([::preprocess::WFSSelectBits]=4)	"::mega::sim-kmove 4"
    set ::pmac::programs([::preprocess::WFSSelectBits]=8)	"::mega::sim-kmove 8"

    puts "Set Select"
    set ::mega::WFSStatusBits 	0
    set ::mega::WFSCamPwr	1
    set ::mega::WFSPleoraPwr	1

    ::mega::sim-update 250
}

