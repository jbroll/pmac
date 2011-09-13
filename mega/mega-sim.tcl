
namespace eval mega {}

set ::mega::tottimer -8388608
set ::mega::exptimer -8388608

proc ::mega::sim-update { update } {
    	set setup mega

	upvar ::${setup}::exposeMode	exposeMode
	upvar ::${setup}::shutterWait	shutterWait
	upvar ::${setup}::shutterSync	shutterSync
	upvar ::${setup}::exptimer	exptimer
	upvar ::${setup}::tottimer	tottimer
	upvar ::${setup}::exposing	exposing
	upvar ::${setup}::timeleft	timeleft
	upvar ::${setup}::elapsed	elapsed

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

    after $update "::mega::sim-update $update"
}

proc ::mega::sim-kmove { bits } {
    after 10000 "set ::mega::WFSStatusBits $bits"
}

proc ::mega::largeBladeAxisPreMove { setup cs axis inc rotary } {
	upvar ::${setup}::exposeMode	exposeMode
	upvar ::${setup}::shutterWait	shutterWait
	upvar ::${setup}::shutterSync	shutterSync
	upvar ::${setup}::exptimer	exptimer
	upvar ::${setup}::tottimer	tottimer
	upvar ::${setup}::exposing	exposing
	upvar ::${setup}::elapsed	elapsed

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
proc ::mega::smallBladeAxisPreMove { setup cs axis inc rotary } {
	upvar ::${setup}::exposeMode	exposeMode
	upvar ::${setup}::shutterWait	shutterWait
	upvar ::${setup}::shutterSync	shutterSync
	upvar ::${setup}::exptimer	exptimer
	upvar ::${setup}::tottimer	tottimer
	upvar ::${setup}::exposing	exposing
	upvar ::${setup}::elapsed	elapsed
	upvar ::${setup}::timestop	timestop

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

proc ::mega::sim-post {} {
    set ::pmac::programs([::preprocess::WFSSelectBits]=2)	"::mega::sim-kmove 2"
    set ::pmac::programs([::preprocess::WFSSelectBits]=4)	"::mega::sim-kmove 4"
    set ::pmac::programs([::preprocess::WFSSelectBits]=8)	"::mega::sim-kmove 8"

    set ::mega::WFSStatusBits 	0

    catch { set ::mega::WFSCamPwr	1 }	; # Must catch because ::mega::WFSPleoraPwr is not set yet.
            set ::mega::WFSPleoraPwr	1

    ::mega::sim-update 250
}

