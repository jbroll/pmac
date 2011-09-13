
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

proc ::mega::largeBladeAxisPreMove { setup cs axis inc rotary } {
	upvar ::${setup}::exposeMode	exposeMode
	upvar ::${setup}::shutterWait	shutterWait
	upvar ::${setup}::shutterSync	shutterSync
	upvar ::${setup}::exptimer	exptimer
	upvar ::${setup}::ttotimer	tottimer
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
	upvar ::${setup}::ttotimer	tottimer
	upvar ::${setup}::exposing	exposing
	upvar ::${setup}::elapsed	elapsed

    while { $shutterSync } { vwait ::${setup}::shutterSync }

    if { $exposeMode > 0 } {
	if { $shutterWait } {
	    while { $exptimer !=  -8388608 } { vwait ::${setup}::exptimer }
	    set shutterWait 0

	    [timestop]     = [tottimer]
	    [elapsed]      = int((8388600 - [tottimer]) / [CYCLES_PER_MSEC])

	    [exposeMode]   = 1
	endif

	if ( [exposeMode] = 1 ) 
	    [exposing]   = 0
	    [exposeMode] = 0
	endif
    }

    after idle [list ::pmac::sim-servo $setup $cs $axis $inc $rotary]
}

proc ::mega::sim-post {} {
    set cs [::preprocess::largeCSNumber]

    set cs [::preprocess::smallCSNumber]

    set ::pmac::programs([::preprocess::WFSSelectBits]=2)	"::mega::sim-kmove 2"
    set ::pmac::programs([::preprocess::WFSSelectBits]=4)	"::mega::sim-kmove 4"
    set ::pmac::programs([::preprocess::WFSSelectBits]=8)	"::mega::sim-kmove 8"

    set ::mega::WFSStatusBits 	0

    catch { set ::mega::WFSCamPwr	1 }	; # Must catch because ::mega::WFSPleoraPwr is not set yet.
            set ::mega::WFSPleoraPwr	1

    ::mega::sim-update 250
}

