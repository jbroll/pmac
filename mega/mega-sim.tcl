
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


proc ::mega::sim-shutterTimer {} {
    if { $::mega::clock && $::mega::exptime } {
	set ::mega::clockcall "::pmac::sim-move mega shutter Abs S L"
    } else {
	::pmac::sim-move mega shutter Abs S L
    }
}
proc ::mega::sim-shutterContinue {} {
    set ::mega::clock 1
    ::pmac::sim-move mega shutter Abs S L
}
proc ::mega::sim-shutterPause {} {
    set ::mega::clock 0
    ::pmac::sim-move mega shutter Abs S L
}


proc ::mega::sim-clock-start {} { set ::mega::clock 1 }
proc ::mega::sim-clock-stop  {} { set ::mega::clock 0 }


proc ::mega::sim-shutter_open_short {} {
    set ::mega::clock 1
    ::pmac::sim-move-nc mega shutter Abs L
    set ::mega::clockcall "::pmac::sim-move mega shutter Abs S"
}

proc ::mega::sim-kmove { bits } {
    after 10000 "set ::mega::WFSStatusBits $bits"
}

proc ::mega::sim-post {} {
    set cs [::preprocess::shutterCSNumber]

    set plc "RESUME PLC [::preprocess::Shutter_OpenShort]"
    set ::pmac::programs($plc)	::mega::sim-shutter_open_short

    set ::pmac::programs(&${cs}B[::preprocess::MoveTimershutter]R)	::mega::sim-shutterTimer
    set ::pmac::programs(&${cs}B[::preprocess::MovePauseshutter]R)	::mega::sim-shutterPause
    set ::pmac::programs(&${cs}B[::preprocess::MoveContinueshutter]R)	::mega::sim-shutterContinue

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

